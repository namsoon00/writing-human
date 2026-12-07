import fcntl
from pathlib import Path
import subprocess
import tempfile
import unittest
from unittest.mock import patch

from sync_main import git, main_worktree, run_latest, synchronize


class SyncMainTest(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory(prefix="writing-main-test-")
        self.addCleanup(temp.cleanup)
        root = Path(temp.name)
        self.origin = root / "origin"
        self.development = root / "development"
        self.main = root / "main"
        git(root, "init", "-q", "-b", "main", str(self.origin))
        git(self.origin, "config", "user.name", "Test")
        git(self.origin, "config", "user.email", "test@example.test")
        self.write_upstream("first")
        git(root, "clone", "-q", str(self.origin), str(self.development))
        git(self.development, "switch", "-q", "-c", "work")
        git(self.development, "worktree", "add", str(self.main), "main")

    def write_upstream(self, value):
        (self.origin / "paper.txt").write_text(value)
        git(self.origin, "add", "paper.txt")
        git(self.origin, "commit", "-q", "-m", value)
        return git(self.origin, "rev-parse", "HEAD").strip()

    def test_updates_main_and_runs_flutter_without_touching_development(self):
        saved = self.development / "paper.txt"
        saved.write_text("my draft edits")
        commit = self.write_upstream("latest")
        self.assertEqual(main_worktree(self.development), self.main.resolve())

        from sync_main import run

        def invoke(*args, **kwargs):
            if args[0] == "flutter":
                self.assertEqual(git(kwargs["cwd"], "rev-parse", "HEAD").strip(), commit)
                self.assertEqual(args[1:], ("run", "-d", "chrome"))
                return ""
            return run(*args, **kwargs)

        with patch("sync_main.run", side_effect=invoke) as invoked:
            run_latest(self.development, ["run", "-d", "chrome"])
        invoked.assert_any_call("flutter", "run", "-d", "chrome", cwd=self.main.resolve())
        self.assertEqual(saved.read_text(), "my draft edits")
        self.assertEqual((self.main / "paper.txt").read_text(), "latest")

    def test_uncommitted_files_prevent_an_update(self):
        local = self.main / "unsaved.txt"
        local.write_text("keep this file")
        self.write_upstream("latest")
        with self.assertRaisesRegex(RuntimeError, "local changes"):
            synchronize(self.main)
        self.assertEqual(local.read_text(), "keep this file")
        self.assertEqual((self.main / "paper.txt").read_text(), "first")

    def test_divergent_commits_prevent_an_update(self):
        git(self.main, "-c", "user.name=Test", "-c", "user.email=test@example.test",
            "commit", "--allow-empty", "-m", "local work")
        before = git(self.main, "rev-parse", "HEAD")
        self.write_upstream("latest")
        with self.assertRaises(subprocess.CalledProcessError):
            synchronize(self.main)
        self.assertEqual(git(self.main, "rev-parse", "HEAD"), before)

    def test_main_is_locked_while_another_command_uses_it(self):
        common = Path(git(self.main, "rev-parse", "--path-format=absolute", "--git-common-dir").strip())
        with (common / "writing-main.lock").open("a") as handle:
            fcntl.flock(handle, fcntl.LOCK_EX)
            with self.assertRaisesRegex(RuntimeError, "already using main"):
                run_latest(self.development, [])


if __name__ == "__main__":
    unittest.main()
