from __future__ import annotations

import importlib.machinery
import importlib.util
import json
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock


PROJECT_ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(PROJECT_ROOT / "bin"))


def load(name: str):
    loader = importlib.machinery.SourceFileLoader(name.replace("-", "_"), str(PROJECT_ROOT / "bin" / name))
    spec = importlib.util.spec_from_loader(loader.name, loader)
    assert spec is not None
    module = importlib.util.module_from_spec(spec)
    loader.exec_module(module)
    return module


class FirefoxHookTests(unittest.TestCase):
    def test_hook_adds_one_line_and_removes_only_that_line(self) -> None:
        theme = load("cozy-theme")
        with tempfile.TemporaryDirectory() as directory:
            profile = Path(directory) / "firefox" / "abc.default"
            (profile / "chrome").mkdir(parents=True)
            (profile / "prefs.js").touch()
            own_rule = "#urlbar { color: red; }\n"
            (profile / "chrome" / "userChrome.css").write_text(own_rule, encoding="utf-8")
            with mock.patch.object(theme, "FIREFOX_ROOTS", (Path(directory) / "firefox",)):
                self.assertEqual(theme.set_firefox(True), 3)
                self.assertEqual(theme.set_firefox(True), 0)  # nothing to repeat
                chrome = (profile / "chrome" / "userChrome.css").read_text(encoding="utf-8")
                self.assertTrue(chrome.startswith("@import url("))
                self.assertIn("legacyUserProfileCustomizations",
                              (profile / "user.js").read_text(encoding="utf-8"))
                theme.set_firefox(False)
            self.assertEqual((profile / "chrome" / "userChrome.css").read_text(encoding="utf-8"), own_rule)
            self.assertFalse((profile / "chrome" / "userContent.css").exists())
            self.assertFalse((profile / "user.js").exists())

    def test_art_without_color_gives_no_accent(self) -> None:
        theme = load("cozy-theme")
        with mock.patch.object(theme, "image_colors", return_value=["#808080", "#101010"]):
            self.assertEqual(theme.music_accent("/any/cover.png"), "")
        with mock.patch.object(theme, "image_colors", return_value=["#101010", "#1f6f8f"]):
            self.assertRegex(theme.music_accent("/any/cover.png"), r"^#[0-9a-f]{6}$")


class ShellContractTests(unittest.TestCase):
    def test_ipc_function_names_avoid_the_word_the_qs_command_line_claims(self) -> None:
        import cozy_ipc
        self.assertNotIn("show", {method for _target, method in cozy_ipc.SHELL_CALLS})

    def test_timer_phrases(self) -> None:
        controller = (PROJECT_ROOT / "config/quickshell/components/TimerController.qml").read_text(
            encoding="utf-8")
        self.assertIn("reloadableId: \"cozyTimers\"", controller)
        self.assertIn("seconds <= 86400", controller)


if __name__ == "__main__":
    unittest.main()
