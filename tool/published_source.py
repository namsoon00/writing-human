"""Resolve and extract the source of the live GitHub Pages deployment."""

from contextlib import contextmanager
import json
from pathlib import Path
import re
import shutil
import subprocess
import tempfile
from urllib.request import Request, urlopen


ROOT = Path(__file__).resolve().parent.parent
API = "https://api.github.com/repos/namsoon00/writing-human"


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


def require_current_release(commit):
    current = published_commit()
    if current != commit:
        raise RuntimeError(
            f"Public Pages changed from {commit[:8]} to {current[:8]}; "
            "run again to match the current deployment"
        )


def fetch_release(commit):
    if shutil.disk_usage(ROOT).free < 10 * 1024**3:
        raise RuntimeError("Free at least 10 GiB before building an app")
    run("git", "fetch", "origin", "main")
    run("git", "merge-base", "--is-ancestor", commit, "origin/main")


def prepare_native_hook(checkout):
    # Older deployments exported a static library without a native link hook.
    hook = checkout / "hook/build.dart"
    if not hook.is_file():
        return
    source = hook.read_text()
    old = ").build(input: input, output: output);"
    if "CLibrary(" in source and source.count(old) == 1:
        hook.write_text(source.replace(old, """).build(
      input: input,
      output: output,
      routing: const [ToAppBundle()],
      linkModePreference: LinkModePreference.dynamic,
    );"""))


@contextmanager
def release_source(commit):
    """Use the tracked files of the deployment, isolated from local edits."""
    fetch_release(commit)
    with tempfile.TemporaryDirectory(prefix="writing-published-source-") as temp:
        scratch = Path(temp)
        checkout = scratch / "source"
        checkout.mkdir()
        archive = scratch / "source.tar"
        run("git", "archive", "--format=tar", f"--output={archive}", commit)
        run("tar", "-xf", str(archive), cwd=checkout)
        archive.unlink()
        print(f"Building the published source in {checkout}", flush=True)
        yield checkout
