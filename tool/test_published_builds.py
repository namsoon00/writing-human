from pathlib import Path
import plistlib
import tempfile
import unittest
from unittest.mock import patch
from zipfile import ZipFile

import build_published_android as android
import build_published_ios as ios
import published_source as source


PUBLISHED = "a" * 40
NEXT = "b" * 40


class PublishedBuildTest(unittest.TestCase):
    def test_a_pending_deployment_keeps_the_last_successful_source(self):
        with patch.object(
            source, "github", side_effect=[
                [{"id": 2, "sha": NEXT}, {"id": 1, "sha": PUBLISHED}],
                [{"state": "in_progress"}],
                [{"state": "success"}],
            ]
        ):
            self.assertEqual(source.published_commit(), PUBLISHED)

    def test_missing_verified_deployment_is_an_error(self):
        with patch.object(source, "github", return_value=[]):
            with self.assertRaisesRegex(RuntimeError, "successful public Pages"):
                source.published_commit()

    def test_older_native_hook_uses_the_same_packaging_fix_on_repeat(self):
        with tempfile.TemporaryDirectory() as temp:
            checkout = Path(temp)
            hook = checkout / "hook/build.dart"
            hook.parent.mkdir()
            hook.write_text("CLibrary().build(input: input, output: output);")
            source.prepare_native_hook(checkout)
            first = hook.read_text()
            self.assertIn("routing: const [ToAppBundle()]", first)
            self.assertIn("linkModePreference: LinkModePreference.dynamic", first)
            source.prepare_native_hook(checkout)
            self.assertEqual(hook.read_text(), first)

    def test_apk_must_contain_the_selected_commit(self):
        with tempfile.TemporaryDirectory() as temp:
            apk = Path(temp) / "app.apk"
            with ZipFile(apk, "w") as bundle:
                bundle.writestr(f"assets/{android.REVISION_FILE}", f"{PUBLISHED}\n")
            android.require_apk_revision(apk, PUBLISHED)
            with self.assertRaisesRegex(RuntimeError, "does not match"):
                android.require_apk_revision(apk, NEXT)

    def test_ios_bundle_must_contain_the_selected_commit(self):
        with tempfile.TemporaryDirectory() as temp:
            app = Path(temp)
            (app / "Info.plist").write_bytes(
                plistlib.dumps({"WritingHumanSourceRevision": PUBLISHED})
            )
            ios.require_bundle_revision(app, PUBLISHED)
            with self.assertRaisesRegex(RuntimeError, "does not match"):
                ios.require_bundle_revision(app, NEXT)

    def test_deployment_change_stops_every_install_path(self):
        for installer, verify, args in (
            (android, "require_apk_revision", {}),
            (ios, "require_bundle_revision", {}),
            (ios, "require_bundle_revision", {"simulator": True}),
        ):
            with self.subTest(installer=installer.__name__, args=args):
                with patch.object(installer, verify), patch.object(installer, "run") as run:
                    with patch.object(source, "published_commit", return_value=NEXT):
                        with self.assertRaisesRegex(RuntimeError, "Public Pages changed"):
                            installer.install_and_launch(Path("app"), PUBLISHED, "test", **args)
                    run.assert_not_called()

    def test_launch_does_not_claim_a_match_if_pages_changed_during_install(self):
        with tempfile.TemporaryDirectory() as temp:
            app = Path(temp)
            (app / "Info.plist").write_bytes(
                plistlib.dumps({"WritingHumanSourceRevision": PUBLISHED})
            )
            with patch.object(ios, "run", side_effect=[None, None, str(app)]) as run:
                with patch.object(source, "published_commit", side_effect=[PUBLISHED, NEXT]):
                    with self.assertRaisesRegex(RuntimeError, "Public Pages changed"):
                        ios.install_and_launch(app, PUBLISHED, "test", simulator=True)
                self.assertEqual(run.call_count, 3)

    def test_android_launch_must_finish_successfully(self):
        with patch.object(android, "require_apk_revision"):
            with patch.object(source, "published_commit", return_value=PUBLISHED):
                with patch.object(android, "run", side_effect=["Success\n", "Status: timeout\n"]):
                    with self.assertRaisesRegex(RuntimeError, "launch could not be confirmed"):
                        android.install_and_launch(Path("app.apk"), PUBLISHED, "test")


if __name__ == "__main__":
    unittest.main()
