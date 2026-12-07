#!/usr/bin/env python3
"""Fast-forward the local main worktree before using it with Flutter."""

import argparse
import fcntl
from pathlib import Path
import subprocess

from published_source import ROOT, run


def git(root, *args):
    return run("git", *args, cwd=root, capture=True)


def main_worktree(root):
    entries = git(root, "worktree", "list", "--porcelain", "-z").split("\0\0")
    for entry in entries:
        fields = entry.split("\0")
        if "branch refs/heads/main" in fields:
            return Path(fields[0].removeprefix("worktree "))
    raise RuntimeError("Check out main in a separate worktree before using this command.")


def synchronize(checkout):
    if git(checkout, "symbolic-ref", "--quiet", "HEAD").strip() != "refs/heads/main":
        raise RuntimeError(f"Expected main in {checkout}.")
    if git(checkout, "status", "--porcelain", "--untracked-files=all"):
        raise RuntimeError(f"main has local changes in {checkout}. Move that work to a branch first.")

    run(
        "git", "fetch", "--no-tags", "origin",
        "+refs/heads/main:refs/remotes/origin/main", cwd=checkout,
    )
    upstream = git(checkout, "rev-parse", "origin/main").strip()
    current = git(checkout, "rev-parse", "HEAD").strip()
    if current != upstream:
        run("git", "merge", "--ff-only", "--no-overwrite-ignore", upstream, cwd=checkout)
    if git(checkout, "rev-parse", "HEAD").strip() != upstream:
        raise RuntimeError(f"Local main contains commits outside origin/main in {checkout}.")
    return upstream


def run_latest(root, flutter_args):
    checkout = main_worktree(root)
    common = Path(git(root, "rev-parse", "--path-format=absolute", "--git-common-dir").strip())
    lock = common / "writing-main.lock"
    if lock.is_symlink():
        raise RuntimeError("The main update lock is a symbolic link.")
    with lock.open("a") as handle:
        try:
            fcntl.flock(handle, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            raise RuntimeError("Another update or Flutter command is already using main.") from None
        commit = synchronize(checkout)
        print(f"Latest main: {commit} in {checkout}", flush=True)
        if flutter_args:
            run("flutter", *flutter_args, cwd=checkout)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("flutter_args", nargs=argparse.REMAINDER, help="Optional Flutter command")
    args = parser.parse_args()
    flutter_args = args.flutter_args
    if flutter_args[:1] == ["--"]:
        flutter_args = flutter_args[1:]
    try:
        run_latest(ROOT, flutter_args)
    except RuntimeError as error:
        parser.exit(1, f"{error}\n")
    except subprocess.CalledProcessError as error:
        if error.stderr:
            parser.exit(error.returncode, error.stderr)
        parser.exit(error.returncode)


if __name__ == "__main__":
    main()
