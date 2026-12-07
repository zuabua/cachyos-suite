from __future__ import annotations

import importlib.util
import sys
import tempfile
import unittest
from importlib.machinery import SourceFileLoader
from pathlib import Path
from unittest import mock


PROJECT_ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(PROJECT_ROOT / "bin"))


def load_helper():
    previous = sys.dont_write_bytecode
    sys.dont_write_bytecode = True
    try:
        loader = SourceFileLoader("cozy_scene", str(PROJECT_ROOT / "bin" / "cozy-scene"))
        module = importlib.util.module_from_spec(importlib.util.spec_from_loader("cozy_scene", loader))
        loader.exec_module(module)
        return module
    finally:
        sys.dont_write_bytecode = previous


scene = load_helper()


class FakeDesktop:
    """Enough of Hyprland to launch windows and record every dispatch."""

    def __init__(self, windows: list[dict] | None = None, opens: bool = True) -> None:
        self.windows = windows or []
        self.opens = opens
        self.dispatched: list[str] = []

    def json(self, resource: str, **_: object) -> list[dict]:
        if resource == "clients":
            return [dict(item) for item in self.windows]
        return [{"id": 0, "x": 0, "y": 0, "width": 2000, "height": 1000, "scale": 2,
                 "focused": True, "activeWorkspace": {"id": 1}}]

    def dispatch(self, expression: str) -> None:
        self.dispatched.append(expression)
        if self.opens and expression.startswith("hl.dsp.exec_cmd"):
            number = len(self.windows) + 1
            self.windows.append(window(f"0x{number}", "app", 1))


def window(address: str, window_class: str, workspace: int) -> dict:
    return {"address": address, "class": window_class, "workspace": {"id": workspace},
            "pid": 0, "at": [0, 0], "size": [10, 10], "monitor": 0, "floating": False}


class SceneTests(unittest.TestCase):
    def setUp(self) -> None:
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        self.root = Path(temporary.name)
        for name, value in (("CONFIG_ROOT", self.root), ("SCENE_ROOT", self.root / "scenes"),
                            ("RUNTIME_ROOT", self.root), ("POLL_SECONDS", 0), ("WINDOW_TIMEOUT", 0.05)):
            patcher = mock.patch.object(scene, name, value)
            patcher.start()
            self.addCleanup(patcher.stop)

    def use(self, desktop: FakeDesktop) -> FakeDesktop:
        for name, value in (("hypr_json", desktop.json), ("hypr_dispatch", desktop.dispatch),
                            ("tmux_clients", lambda: []),
                            ("desktop_entries", lambda: [{"id": "app", "Exec": "app"}])):
            patcher = mock.patch.object(scene, name, value)
            patcher.start()
            self.addCleanup(patcher.stop)
        patcher = mock.patch.object(scene.shutil, "which", lambda name: f"/usr/bin/{name}")
        patcher.start()
        self.addCleanup(patcher.stop)
        return desktop

    def test_names_cannot_leave_the_scene_folder(self) -> None:
        for name in ("../../etc/passwd", "/tmp/x", "a/../b", "Høj fart"):
            self.assertEqual(scene.scene_path(name).parent, self.root / "scenes")
        for name in ("", "   ", "../..", "x" * 49):
            with self.assertRaises(scene.SceneError):
                scene.clean_name(name)

    def test_places_follow_the_workspace_split_of_each_machine(self) -> None:
        self.assertEqual(scene.place_of(6, 5), ("secondary", 1))
        self.assertEqual(scene.workspace_for("secondary", 1, 5), 6)
        self.assertEqual(scene.workspace_for("secondary", 1, 3), 4)
        self.assertEqual(scene.workspace_for("primary", 5, 3), 3)
        self.assertEqual(scene.workspace_for("secondary", 5, 10), 10)

    def test_lua_quoting_cannot_end_the_string(self) -> None:
        self.assertEqual(scene.lua_quote('a"b\\c\nd'), '"a\\"b\\\\c\\010d"')

    def test_save_refuses_to_overwrite_and_backs_up_when_replacing(self) -> None:
        self.use(FakeDesktop([window("0x1", "app", 2), window("0x2", "app", -98)]))
        self.assertEqual(scene.save("Work", False, True), "1 window · 1 workspace")
        with self.assertRaises(scene.SceneError):
            scene.save("work", False)
        scene.save("work", True, True)
        self.assertTrue((self.root / "scenes" / "work.json.bak").is_file())
        self.assertEqual([item["id"] for item in scene.list_scenes()], ["work"])

    def test_delete_hides_the_scene_but_keeps_a_copy(self) -> None:
        self.use(FakeDesktop([window("0x1", "app", 1)]))
        scene.save("Work", False)
        scene.run(scene.parser().parse_args(["delete", "work"]))
        self.assertEqual(scene.list_scenes(), [])
        self.assertTrue((self.root / "scenes" / "work.json.bak").is_file())

    def test_open_launches_missing_windows_once_and_places_them(self) -> None:
        desktop = self.use(FakeDesktop([window("0x1", "app", 3)]))
        saved = {"windows": [{"class": "app", "app": "app", "screen": "primary", "slot": 3},
                             {"class": "app", "app": "app", "screen": "primary", "slot": 4}]}
        self.assertEqual(scene.restore(saved), (1, []))
        launches = [item for item in desktop.dispatched if "exec_cmd" in item]
        self.assertEqual(launches, ['hl.dsp.exec_cmd("gtk-launch app", { workspace = "4 silent" })'])
        self.assertIn('workspace = "4", follow = false, window = "address:0x2"', desktop.dispatched[-1])

    def test_default_scene_saves_and_opens_on_the_focused_workspace(self) -> None:
        self.use(FakeDesktop([window("0x1", "app", 1), window("0x2", "app", 2)]))
        self.assertIn("1 window ·", scene.save("Here", False))
        saved = scene.load_scene(scene.scene_path("here"))
        desktop = self.use(FakeDesktop([window("0x1", "app", 1)]))
        patcher = mock.patch.object(scene, "focused_workspace", lambda _: 7)
        patcher.start()
        self.addCleanup(patcher.stop)
        self.assertEqual(scene.restore(saved), (1, []))
        self.assertIn('workspace = "7 silent"', desktop.dispatched[0])
        self.assertFalse(any("hl.dsp.focus" in item for item in desktop.dispatched))

    def test_open_never_touches_existing_windows(self) -> None:
        desktop = self.use(FakeDesktop([window("0x1", "app", 1), window("0x9", "other", 1)]))
        saved = {"windows": [{"class": "app", "app": "app", "screen": "primary", "slot": 1}]}
        self.assertEqual(scene.restore(saved), (0, []))
        self.assertEqual(desktop.dispatched, ['hl.dsp.focus({ workspace = "1" })'])

    def test_missing_apps_and_silent_apps_are_reported(self) -> None:
        self.use(FakeDesktop(opens=False))
        saved = {"windows": [{"class": "gone", "app": "gone", "screen": "primary", "slot": 1},
                             {"class": "app", "app": "app", "screen": "primary", "slot": 1}]}
        self.assertEqual(scene.restore(saved), (
            0, ["gone is not installed", "app did not open a new window"]))

    def test_terminal_matches_by_folder(self) -> None:
        folder = str(self.root)
        entry = {"class": "kitty", "cwd": folder, "screen": "primary", "slot": 1}
        windows = [window("0x1", "kitty", 1), window("0x2", "kitty", 1)]
        find = lambda folders: scene.already_open(entry, 1, windows, set(), folders)
        self.assertEqual(find({"0x1": folder + "/sub", "0x2": folder}), "0x2")
        self.assertEqual(find({"0x1": folder + "/sub", "0x2": "~"}), "0x1")
        self.assertEqual(find({"0x1": folder + "-other", "0x2": "~"}), "")

    def test_invalid_scene_files_are_rejected_and_hidden(self) -> None:
        (self.root / "scenes").mkdir()
        path = self.root / "scenes" / "bad.json"
        for content in ("{", '{"version":1,"name":"x","windows":[{"class":"a"}]}', '{"version":9}'):
            path.write_text(content, encoding="utf-8")
            with self.assertRaises(scene.SceneError):
                scene.load_scene(path)
            self.assertEqual(scene.list_scenes(), [])

    def test_launcher_and_installer_are_wired(self) -> None:
        launcher = (PROJECT_ROOT / "config/quickshell/components/LauncherOverlay.qml").read_text()
        self.assertIn('"apps", "scenes", "settings"', launcher)
        self.assertIn('"open", "--notify", result.sceneId', launcher)
        self.assertIn("/bin/cozy-scene", (PROJECT_ROOT / "install/bootstrap.sh").read_text())


if __name__ == "__main__":
    unittest.main()
