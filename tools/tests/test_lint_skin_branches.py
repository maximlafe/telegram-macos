import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

TOOLS = Path(__file__).resolve().parents[1]


class SkinBranchTests(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.root = Path(directory.name)
        self.git("init", "-q")
        (self.root / "tools").mkdir()
        shutil.copyfile(TOOLS / "lint-skin-branches", self.root / "tools/lint-skin-branches")

    def git(self, *args):
        subprocess.run(["git", *args], cwd=self.root, check=True)

    def track(self, path, text):
        file = self.root / path
        file.parent.mkdir(parents=True, exist_ok=True)
        file.write_text(text, encoding="utf-8")
        self.git("add", "--", path)

    def lint(self):
        return subprocess.run([sys.executable, "-X", "utf8", "-B", "tools/lint-skin-branches", "--ci"],
                              cwd=self.root, capture_output=True, encoding="utf-8")

    def test_git_quoting_does_not_hide_skin_branches(self):
        self.track("packages/Feature/Экран.swift", "let hidden = LoomSkinHost.tabBarHidden\n")
        self.track("packages/Feature/界面.loom", "let panels = skin.panels\n")
        self.track("packages/Feature/Page\u2028Title.loom", "let title = skin.header\n")
        for quote in ("true", "false"):
            with self.subTest(quote=quote):
                self.git("config", "core.quotePath", quote)
                result = self.lint()
                self.assertEqual(result.returncode, 1, result.stderr)
                self.assertIn("packages/Feature/Экран.swift:1: LoomSkinHost.tabBarHidden", result.stdout)
                self.assertIn("packages/Feature/界面.loom:1: skin.panels", result.stdout)
                self.assertIn("packages/Feature/Page\u2028Title.loom:1: skin.header", result.stdout)

    def test_quoted_paths_still_respect_exclusions(self):
        self.git("config", "core.quotePath", "true")
        self.track("skins/Example/界面.loom", "let panels = skin.panels\n")
        self.track("packages/Feature/Tests/Экран.swift", "let hidden = LoomSkinHost.tabBarHidden\n")
        self.track("packages/Feature/界面.test.loom", "let panels = skin.panels\n")
        result = self.lint()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("skin branches: 0 in 0 files", result.stdout)


if __name__ == "__main__":
    unittest.main()
