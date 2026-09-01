from __future__ import annotations

import json
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock


PROJECT_ROOT = Path(__file__).resolve().parents[1]
BIN = PROJECT_ROOT / "bin"
sys.path.insert(0, str(BIN))

from cozy_ipc import IpcError, hypr_json, shell_call  # noqa: E402


class DesktopCommunicationTests(unittest.TestCase):
    def test_hypr_query_is_allowlisted_and_json_typed(self) -> None:
        observed: list[str] = []

        def runner(command: list[str], **_kwargs: object) -> subprocess.CompletedProcess[str]:
            observed.extend(command)
            return subprocess.CompletedProcess(command, 0, stdout='[{"name":"DP-1"}]', stderr="")

        value = hypr_json(
            "monitors", expected_type=list, runner=runner, executable="/bin/true"
        )
        self.assertEqual(value, [{"name": "DP-1"}])
        self.assertEqual(observed, ["/bin/true", "-j", "monitors"])
        with self.assertRaises(ValueError):
            hypr_json("keyword", runner=runner, executable="/bin/true")

    def test_invalid_response_does_not_echo_compositor_content(self) -> None:
        private = "private-window-title"

        def runner(command: list[str], **_kwargs: object) -> subprocess.CompletedProcess[str]:
            return subprocess.CompletedProcess(command, 0, stdout=private, stderr="")

        with self.assertRaises(IpcError) as caught:
            hypr_json("activewindow", runner=runner, executable="/bin/true")
        self.assertEqual(caught.exception.code, 65)
        self.assertNotIn(private, str(caught.exception))

    def test_query_timeout_is_fixed_and_bounded(self) -> None:
        def runner(command: list[str], **_kwargs: object) -> subprocess.CompletedProcess[str]:
            raise subprocess.TimeoutExpired(command, 4, output="private-window-title")

        with self.assertRaises(IpcError) as caught:
            hypr_json("clients", runner=runner, executable="/bin/true")
        self.assertEqual(caught.exception.reason, "timed out")
        self.assertNotIn("private-window-title", str(caught.exception))

    @mock.patch("cozy_ipc.record_event")
    def test_successful_shell_call_is_allowlisted_and_diagnostically_quiet(
        self, event: mock.Mock
    ) -> None:
        observed: list[str] = []

        def runner(command: list[str], **_kwargs: object) -> subprocess.CompletedProcess[str]:
            observed.extend(command)
            return subprocess.CompletedProcess(command, 0, stdout="", stderr="")

        shell_call(
            "settings", "open", ["appearance"],
            runner=runner, executable="/bin/true",
        )
        self.assertEqual(
            observed,
            ["/bin/true", "ipc", "call", "settings", "open", "appearance"],
        )
        event.assert_not_called()
        with self.assertRaises(ValueError):
            shell_call("settings", "open", ["private-page"], executable="/bin/true")
        shell_call("settings", "open", ["backup"], executable="/bin/true")
        with self.assertRaises(ValueError):
            shell_call("unknown", "toggle", executable="/bin/true")

    @mock.patch("cozy_ipc.record_event")
    def test_shell_rejection_discards_backend_output(self, event: mock.Mock) -> None:
        private = "private-shell-response"

        def runner(command: list[str], **_kwargs: object) -> subprocess.CompletedProcess[str]:
            return subprocess.CompletedProcess(command, 9, stdout=private, stderr=private)

        with self.assertRaises(IpcError) as caught:
            shell_call("launcher", "toggle", runner=runner, executable="/bin/false")
        self.assertEqual(caught.exception.code, 9)
        self.assertNotIn(private, str(caught.exception))
        event.assert_called_once_with(
            "desktop_ipc", "shell_call_failed",
            severity="warning", outcome="failure", code=9,
        )

    def test_python_adopters_share_one_hyprland_fixture(self) -> None:
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            backend = root / "hyprctl-fixture"
            backend.write_text(
                """#!/bin/sh
case "$2" in
  monitors) printf '%s\\n' '[{"name":"DP-1","description":"Fixture Display","focused":true,"width":1920,"height":1080,"scale":1}]' ;;
  devices) printf '%s\\n' '{"keyboards":[{"name":"Fixture Keyboard","address":"1","main":true}],"mice":[],"touch":[]}' ;;
  activewindow) printf '%s\\n' '{"class":"FixtureApp","initialClass":"FixtureInitial","title":"Private Fixture Title","workspace":{"id":3}}' ;;
  clients) printf '%s\\n' '[]' ;;
  binds) printf '%s\\n' '[]' ;;
  *) exit 4 ;;
esac
""",
                encoding="utf-8",
            )
            backend.chmod(0o700)
            environment = {
                **os.environ,
                "XDG_CONFIG_HOME": str(root / "config"),
                "XDG_STATE_HOME": str(root / "state"),
                "COZY_HYPRCTL_COMMAND": str(backend),
                "COZY_GAME_NO_APPLY": "1",
            }

            def run(helper: str, *arguments: str) -> dict[str, object]:
                result = subprocess.run(
                    [str(BIN / helper), *arguments], env=environment,
                    text=True, capture_output=True, check=False, timeout=10,
                )
                self.assertEqual(result.returncode, 0, result.stderr)
                return json.loads(result.stdout)

            setup = run("cozy-setup", "status")
            self.assertEqual(setup["monitors"][0]["name"], "DP-1")
            input_status = run("cozy-input", "status")
            self.assertEqual(input_status["devices"]["keyboards"][0]["name"], "Fixture Keyboard")
            clipboard = run("cozy-clipboard", "status")
            self.assertEqual(clipboard["active_applications"], ["fixtureapp", "fixtureinitial"])
            windows = run("cozy-window-rules", "status")
            self.assertEqual(windows["active"]["workspace"], 3)
            game = run("cozy-game-auto", "status")
            self.assertTrue(game["available"])


if __name__ == "__main__":
    unittest.main()
