#!/usr/bin/env python3
"""Build or install the Android counterpart of the live GitHub Pages release."""

import argparse
from pathlib import Path
import shutil
import tempfile
from zipfile import ZipFile

from published_source import (
    ROOT,
    prepare_native_hook,
    published_commit,
    release_source,
    require_current_release,
    run,
)


RELEASE = ROOT.parent / "writing_app-android-release"
REVISION_FILE = "writing_human_source_revision.txt"
ACTIVITY = "com.writinghuman.writing_human/.MainActivity"


def require_apk_revision(apk, commit):
    with ZipFile(apk) as bundle:
        entry = f"assets/{REVISION_FILE}"
        if bundle.namelist().count(entry) == 1:
            if bundle.read(entry) == f"{commit}\n".encode("ascii"):
                return
    raise RuntimeError("Android APK does not match the public Pages source")


def android_apk(commit):
    folder = RELEASE / commit
    apk = folder / "app-release.apk"
    if any(path.is_symlink() for path in (RELEASE, folder, apk)):
        raise RuntimeError("The Android release path is a symbolic link")
    if not apk.exists():
        with release_source(commit) as checkout:
            prepare_native_hook(checkout)
            assets = checkout / "android/app/src/main/assets"
            assets.mkdir(parents=True, exist_ok=True)
            with (assets / REVISION_FILE).open("x", encoding="ascii") as revision:
                revision.write(f"{commit}\n")
            run("flutter", "build", "apk", "--release", cwd=checkout)
            built = checkout / "build/app/outputs/flutter-apk/app-release.apk"
            require_apk_revision(built, commit)
            folder.mkdir(parents=True, exist_ok=True)
            with tempfile.TemporaryDirectory(prefix=".writing-apk-", dir=folder) as temp:
                staged = Path(temp) / apk.name
                shutil.copyfile(built, staged)
                staged.rename(apk)
    require_apk_revision(apk, commit)
    return apk


def install_and_launch(apk, commit, device):
    require_apk_revision(apk, commit)
    require_current_release(commit)
    response = run("adb", "-s", device, "install", "-r", str(apk), capture=True)
    if "Success" not in response.splitlines():
        raise RuntimeError(f"Android install could not be confirmed:\n{response.strip()}")
    response = run(
        "adb", "-s", device, "shell", "am", "start", "-S", "-W", "-n", ACTIVITY, capture=True
    )
    if "Status: ok" not in response.splitlines():
        raise RuntimeError(f"Android launch could not be confirmed:\n{response.strip()}")
    require_current_release(commit)
    print(f"Installed and launched the app from the public Pages source: {commit}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--show-source", action="store_true")
    parser.add_argument("--device", help="Install and launch on this Android device")
    args = parser.parse_args()
    commit = published_commit()
    print(f"Public Pages source: {commit}", flush=True)
    if args.show_source:
        return
    apk = android_apk(commit)
    require_current_release(commit)
    print(f"Android build: {apk}", flush=True)
    if args.device:
        install_and_launch(apk, commit, args.device)


if __name__ == "__main__":
    main()
