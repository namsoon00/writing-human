#!/usr/bin/env python3
"""Build or install the iPhone counterpart of the live GitHub Pages release."""

import argparse
from datetime import datetime, timezone
import fcntl
import hashlib
import json
import plistlib
import re
import shutil
import subprocess
import tempfile
from pathlib import Path
from urllib.request import Request, urlopen


ROOT = Path(__file__).resolve().parent.parent
RELEASE = ROOT.parent / "writing_app-ios-release"
API = "https://api.github.com/repos/namsoon00/writing-human"
CACHE = RELEASE / ".incremental"


def run(*args, cwd=None, capture=False):
    return subprocess.run(
        args, cwd=cwd or ROOT, check=True, capture_output=capture, text=True
    ).stdout


def github(path):
    request = Request(API + path, headers={"Accept": "application/vnd.github+json"})
    with urlopen(request, timeout=15) as response:
        return json.load(response)


def published_commit():
    for deployment in github("/deployments?environment=github-pages&per_page=10"):
        statuses = github(f"/deployments/{int(deployment['id'])}/statuses?per_page=1")
        if statuses and statuses[0]["state"] == "success":
            commit = deployment["sha"]
            if re.fullmatch(r"[a-f0-9]{40}", commit):
                return commit
    raise RuntimeError("Could not confirm a successful public Pages deployment")


def prepare_ios(checkout, commit):
    # Older published revisions split compilation from a link hook they lack.
    hook = checkout / "hook/build.dart"
    if hook.is_file():
        source = hook.read_text()
        old = ").build(input: input, output: output);"
        if "CLibrary(" in source and source.count(old) == 1:
            hook.write_text(source.replace(old, """).build(
      input: input,
      output: output,
      routing: const [ToAppBundle()],
      linkModePreference: LinkModePreference.dynamic,
    );"""))
    info = checkout / "ios/Runner/Info.plist"
    data = plistlib.loads(info.read_bytes())
    if data.get("WritingHumanSourceRevision") != commit:
        data["WritingHumanSourceRevision"] = commit
        info.write_bytes(plistlib.dumps(data, sort_keys=False))

    # Reuse the locked ONNX pod already installed on this Mac, if available.
    source = ROOT / "ios"
    target = checkout / "ios"
    manifest = source / "Pods/Manifest.lock"
    if not manifest.is_file() or manifest.read_bytes() != (target / "Podfile.lock").read_bytes():
        return
    target_podfile = target / "Podfile"
    podfile = target_podfile.read_text()
    if ":path => '../../locked-onnxruntime-c-" in podfile:
        return
    runner = "target 'Runner' do\n"
    if podfile.count(runner) != 1:
        return
    local_pods = []
    for name, shard in (("onnxruntime-c", "3/a/a"), ("onnxruntime-objc", "8/2/b")):
        package = source / "Pods" / name
        version = re.search(rf"^  - {name} \(([\d.]+)\)", manifest.read_text(), re.MULTILINE)
        if not version or not package.is_dir():
            return
        spec = Path.home() / ".cocoapods/repos/trunk/Specs" / shard / name / version[1] / f"{name}.podspec.json"
        if not spec.is_file() or json.loads(spec.read_text()).get("version") != version[1]:
            return
        local = checkout.parent / f"locked-{name}-{version[1]}"
        if local.is_symlink():
            raise RuntimeError("The local CocoaPods cache is a symbolic link")
        if not local.exists():
            with tempfile.TemporaryDirectory(prefix=".writing-pod-", dir=CACHE) as temp:
                copy = Path(temp) / "pod"
                shutil.copytree(package, copy, symlinks=True)
                shutil.copyfile(spec, copy / spec.name)
                copy.rename(local)
        elif (local / spec.name).read_bytes() != spec.read_bytes():
            raise RuntimeError(f"Cached pod specification differs for {name}")
        local_pods.append(f"  pod '{name}', :path => '../../{local.name}'\n")
    target_podfile.write_text(podfile.replace(runner, runner + "".join(local_pods)))
    print("Reused installed ONNX Runtime pods from the matching dependency lock", flush=True)


def verify_signatures(app, scratch):
    # Flutter 3.41 may embed native assets with an ad hoc signature on iOS.
    prefix = str(scratch / "signing-cert-")
    run("codesign", "-d", "--extract-certificates=" + prefix, str(app), capture=True)
    identity = hashlib.sha1(Path(prefix + "0").read_bytes()).hexdigest()
    changed = False
    for framework in (app / "Frameworks").glob("*.framework"):
        signature = subprocess.run(
            ["codesign", "-dvv", str(framework)], capture_output=True, text=True
        )
        if signature.returncode or "Signature=adhoc" in signature.stderr:
            run("codesign", "--force", "--sign", identity, str(framework))
            changed = True
    if changed:
        run("codesign", "--force", "--sign", identity,
            "--preserve-metadata=identifier,entitlements,flags,runtime", str(app))
    run("codesign", "--verify", "--deep", "--strict", str(app))


def verified_revision(app, commit):
    plist = plistlib.loads((app / "Info.plist").read_bytes())
    if plist.get("WritingHumanSourceRevision") != commit:
        raise RuntimeError("iPhone build does not match the public Pages source")
    run("codesign", "--verify", "--deep", "--strict", str(app))
    profiles = (
        app / "embedded.mobileprovision",
        app / "PlugIns/SourceShare.appex/embedded.mobileprovision",
    )
    return all(
        plistlib.loads(subprocess.check_output(["security", "cms", "-D", "-i", str(path)]))[
            "ExpirationDate"
        ].replace(tzinfo=timezone.utc) > datetime.now(timezone.utc)
        for path in profiles
    )


def checkout_state(checkout):
    status = run("git", "status", "--porcelain", "-z", cwd=checkout, capture=True)
    if any(row.startswith("?? ") for row in status.split("\0")):
        raise RuntimeError("Unexpected files in the iPhone build worktree; preserved them")
    patch = run("git", "diff", "--no-ext-diff", "--binary", "HEAD", cwd=checkout, capture=True)
    return {
        "commit": run("git", "rev-parse", "HEAD", cwd=checkout, capture=True).strip(),
        "digest": hashlib.sha256((status + patch).encode()).hexdigest(),
    }


def save_checkout_state(checkout):
    state = CACHE / "state.json"
    with tempfile.TemporaryDirectory(prefix=".writing-state-", dir=CACHE) as temp:
        pending = Path(temp) / "state.json"
        pending.write_text(json.dumps(checkout_state(checkout)))
        pending.replace(state)


def prepare_checkout(commit):
    checkout = CACHE / "source"
    state = CACHE / "state.json"
    if CACHE.is_symlink() or checkout.is_symlink() or state.is_symlink():
        raise RuntimeError("The incremental build cache is a symbolic link")
    CACHE.mkdir(exist_ok=True)
    if not checkout.exists():
        run("git", "worktree", "add", "--detach", str(checkout), commit)
        save_checkout_state(checkout)
        return checkout

    common = run("git", "rev-parse", "--path-format=absolute", "--git-common-dir", capture=True)
    linked = run("git", "rev-parse", "--path-format=absolute", "--git-common-dir",
                 cwd=checkout, capture=True)
    if not (checkout / ".git").is_file() or common.strip() != linked.strip():
        raise RuntimeError("The incremental directory is not this repository's worktree")
    observed = checkout_state(checkout)
    if not state.is_file() or json.loads(state.read_text()) != observed:
        raise RuntimeError("The iPhone build worktree changed outside the tool; preserved it")
    if observed["commit"] != commit:
        # Restore only the previously recorded generator changes before switching.
        run("git", "restore", "--staged", "--worktree", "--source=HEAD", "--", ".", cwd=checkout)
        run("git", "switch", "--detach", commit, cwd=checkout)
        save_checkout_state(checkout)
    print("Reusing the iPhone worktree and its build caches", flush=True)
    return checkout


def trim_build_cache(checkout):
    folders = [checkout / name for name in ("build", ".dart_tool")]
    folders = [path for path in folders if path.is_dir() and not path.is_symlink()]
    if not folders:
        return
    sizes = run("du", "-sk", *(str(path) for path in folders), capture=True)
    gib = 1024**3
    size_kib = sum(int(line.split()[0]) for line in sizes.splitlines())
    if size_kib < 6 * gib // 1024 and shutil.disk_usage(RELEASE).free >= 30 * gib:
        return
    protected = {".ipa", ".aab", ".xcarchive", ".jks", ".keystore",
                 ".sqlite", ".sqlite3", ".db", ".zip"}
    removed = False
    for path in folders:
        ignored = subprocess.run(
            ["git", "check-ignore", "-q", "--", path.name], cwd=checkout
        )
        if ignored.returncode or run("git", "ls-files", "--", path.name, cwd=checkout, capture=True):
            continue
        if any(file.name == ".git" or file.suffix.lower() in protected for file in path.rglob("*")):
            print(f"Kept {path.name} because it contains additional artifacts", flush=True)
            continue
        shutil.rmtree(path)
        removed = True
    if removed:
        print("Trimmed generated iPhone build caches to reclaim disk space", flush=True)


def build(commit):
    if shutil.disk_usage(ROOT).free < 10 * 1024**3:
        raise RuntimeError("Free at least 10 GiB before building the iPhone app")
    run("git", "fetch", "origin", "main")
    run("git", "merge-base", "--is-ancestor", commit, "origin/main")
    if RELEASE.is_symlink():
        raise RuntimeError("The release folder is a symbolic link")
    RELEASE.mkdir(exist_ok=True)
    if (RELEASE / commit).is_symlink():
        raise RuntimeError("The release version folder is a symbolic link")

    checkout = prepare_checkout(commit)
    with tempfile.TemporaryDirectory(prefix="writing-published-ios-") as temp:
        scratch = Path(temp)
        try:
            prepare_ios(checkout, commit)
            run("flutter", "build", "ios", "--release", cwd=checkout)
            app = checkout / "build/ios/iphoneos/Runner.app"
            verify_signatures(app, scratch)
            with tempfile.TemporaryDirectory(prefix=".writing-ios-stage-", dir=RELEASE) as staging:
                stage = Path(staging) / "verified"
                stage.mkdir()
                shutil.copytree(app, stage / "Runner.app", symlinks=True)
                if not verified_revision(stage / "Runner.app", commit):
                    raise RuntimeError("The new iPhone build has an expired signing profile")
                final = RELEASE / commit
                if final.exists():
                    if list(final.iterdir()) != [final / "Runner.app"] or verified_revision(
                        final / "Runner.app", commit
                    ):
                        raise RuntimeError(f"A usable or nonstandard build already exists at {final}")
                    backup = Path(staging) / "expired"
                    final.rename(backup)
                    try:
                        stage.rename(final)
                    except OSError:
                        backup.rename(final)
                        raise
                else:
                    stage.rename(final)
            trim_build_cache(checkout)
        finally:
            save_checkout_state(checkout)
    return final / "Runner.app"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--show-source", action="store_true")
    parser.add_argument("--device", help="Install and launch on this iPhone after verifying the build")
    args = parser.parse_args()
    commit = published_commit()
    print(f"Public Pages source: {commit}", flush=True)
    if args.show_source:
        return
    if RELEASE.is_symlink() or (RELEASE / commit).is_symlink():
        raise RuntimeError("The release folder is a symbolic link")
    app = RELEASE / commit / "Runner.app"
    if app.is_symlink():
        raise RuntimeError("The cached app is a symbolic link")
    if not app.exists() or not verified_revision(app, commit):
        RELEASE.mkdir(exist_ok=True)
        lock = RELEASE / ".build.lock"
        if lock.is_symlink():
            raise RuntimeError("The build lock is a symbolic link")
        with lock.open("a") as handle:
            try:
                fcntl.flock(handle, fcntl.LOCK_EX | fcntl.LOCK_NB)
            except BlockingIOError as error:
                raise RuntimeError("An iPhone build is already running on this Mac") from error
            if not app.exists() or not verified_revision(app, commit):
                app = build(commit)
    print(f"iPhone build: {app}", flush=True)
    if args.device:
        if published_commit() != commit:
            raise RuntimeError("Pages changed while building; run again for its new release")
        run("xcrun", "devicectl", "device", "install", "app", "--device", args.device, str(app))
        run("xcrun", "devicectl", "device", "process", "launch", "--device", args.device,
            "com.writinghuman.writingHuman")


if __name__ == "__main__":
    main()
