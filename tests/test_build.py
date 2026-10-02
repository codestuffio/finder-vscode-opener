"""Exercise real macOS compilation and packaging without launching an editor."""
import plistlib
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest
import os


@unittest.skipUnless(sys.platform == "darwin", "Requires macOS build tools")
class BuildTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(prefix="finder-opener-test-")
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.repo = self.root / "example with spaces"
        source = Path(__file__).resolve().parents[1]
        shutil.copytree(source, self.repo, ignore=shutil.ignore_patterns(
            ".git", "dist", "__pycache__"))

    def editor(self, identifier):
        app = self.root / "Editor's test app.app"
        contents = app / "Contents"
        contents.mkdir(parents=True, exist_ok=True)
        with (contents / "Info.plist").open("wb") as handle:
            plistlib.dump({"CFBundleIdentifier": identifier}, handle)
        return app

    def build(self, args, editor):
        env = os.environ.copy()
        env["VSCODE_APP_PATH"] = str(editor)
        return subprocess.run(["bash", "scripts/build.sh", *args], cwd=self.repo,
                              env=env, text=True, capture_output=True)

    def check_bundle(self, variant, identifier, name):
        editor = self.editor(identifier)
        result = self.build([variant], editor)
        self.assertEqual(result.returncode, 0, result.stderr)
        app = self.repo / "dist" / name
        with (app / "Contents/Info.plist").open("rb") as handle:
            info = plistlib.load(handle)
        self.assertEqual(info["CFBundleIdentifier"],
                         f"io.codestuff.finder-vscode-opener.{variant}")
        self.assertNotIn("CFBundleIconName", info)
        icon = app / "Contents/Resources" / info["CFBundleIconFile"]
        self.assertEqual(icon.read_bytes(),
                         (self.repo / "assets/FinderOpener.icns").read_bytes())
        script = subprocess.check_output(["osadecompile", str(
            app / "Contents/Resources/Scripts/main.scpt")], text=True)
        self.assertIn(f'property editorBundleID : "{identifier}"', script)
        subprocess.run(["codesign", "--verify", "--strict", str(app)], check=True)

        stale = app / "Contents/obsolete.txt"
        stale.write_text("Resource left behind by a previous build")
        result = self.build([variant], editor)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertFalse(stale.exists())
        subprocess.run(["codesign", "--verify", "--strict", str(app)], check=True)

    def test_stable_build_and_rebuild(self):
        self.check_bundle("stable", "com.microsoft.VSCode", "Open in VS Code.app")

    def test_insiders_build_and_rebuild(self):
        self.check_bundle("insiders", "com.microsoft.VSCodeInsiders",
                          "Open in VS Code Insiders.app")

    def test_default_variant(self):
        result = self.build([], self.editor("com.microsoft.VSCode"))
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertTrue((self.repo / "dist/Open in VS Code.app").is_dir())

    def test_invalid_arguments(self):
        for args in [["unknown"], ["stable", "extra"]]:
            with self.subTest(args=args):
                result = self.build(args, self.root / "missing.app")
                self.assertEqual(result.returncode, 2)
                self.assertIn("Usage:", result.stderr)
                self.assertFalse((self.repo / "dist").exists())

    def test_missing_or_wrong_editor(self):
        for editor in [self.root / "missing.app",
                       self.editor("com.microsoft.VSCodeInsiders")]:
            with self.subTest(editor=editor):
                result = self.build(["stable"], editor)
                self.assertEqual(result.returncode, 1)
                self.assertIn("Cannot find stable VS Code", result.stderr)
                self.assertFalse((self.repo / "dist").exists())

    def test_dist_symlink_does_not_modify_target(self):
        target = self.root / "outside"
        target.mkdir()
        sentinel = target / "keep.txt"
        sentinel.write_text("Keep this file")
        (self.repo / "dist").symlink_to(target, target_is_directory=True)
        result = self.build(["stable"], self.editor("com.microsoft.VSCode"))
        self.assertEqual(result.returncode, 1)
        self.assertIn("dist symlink", result.stderr)
        self.assertEqual(sentinel.read_text(), "Keep this file")
        self.assertEqual(list(target.iterdir()), [sentinel])


if __name__ == "__main__":
    unittest.main()
