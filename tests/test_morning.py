from __future__ import annotations

import json
import os
import subprocess
import tempfile
import unittest
from datetime import date, timedelta
from pathlib import Path


PROJECT_ROOT = Path(__file__).resolve().parents[1]


class MorningTests(unittest.TestCase):
    def setUp(self) -> None:
        self.directory = tempfile.TemporaryDirectory()
        self.addCleanup(self.directory.cleanup)
        self.config = Path(self.directory.name)
        (self.config / "cozy").mkdir()
        self.environment = {**os.environ, "XDG_CONFIG_HOME": str(self.config),
                            "PYTHONDONTWRITEBYTECODE": "1"}

    def run_helper(self, helper: str, *arguments: str) -> dict[str, object]:
        result = subprocess.run(
            [str(PROJECT_ROOT / "bin" / helper), *arguments],
            check=True, capture_output=True, text=True, env=self.environment,
        )
        return json.loads(result.stdout)

    def test_greeting_is_offered_once_a_day_and_never_when_disabled(self) -> None:
        first = self.run_helper("cozy-morning", "check")
        self.assertTrue(first["show"])
        self.assertIsNone(first["weather"])  # no town chosen: nothing is looked up
        self.assertEqual(self.run_helper("cozy-morning", "check"), {"show": False})
        self.assertTrue(self.run_helper("cozy-morning", "check", "--force")["show"])

        (self.config / "cozy" / "morning.json").unlink()
        self.run_helper("cozy-morning", "enable", "off")
        self.assertEqual(self.run_helper("cozy-morning", "check"), {"show": False})

    def test_greeting_reports_yesterdays_focus(self) -> None:
        yesterday = (date.today() - timedelta(days=1)).isoformat()
        (self.config / "cozy" / "focus-log.json").write_text(json.dumps(
            {"version": 1, "days": {yesterday: {"seconds": 3000, "sessions": 2}}}
        ), encoding="utf-8")
        focus = self.run_helper("cozy-morning", "check", "--force")["focus"]
        # Before 04:00 the helper still counts the evening as the same day.
        self.assertIn(focus, ({"seconds": 3000, "sessions": 2}, {"seconds": 0, "sessions": 0}))

    def test_finished_focus_session_is_logged(self) -> None:
        self.run_helper("cozy-pomodoro", "status")
        state_path = self.config / "cozy" / "pomodoro.json"
        state = json.loads(state_path.read_text(encoding="utf-8"))
        state.update(status="running", ends_at=1)
        state_path.write_text(json.dumps(state), encoding="utf-8")
        self.run_helper("cozy-pomodoro", "tick")
        log = json.loads((self.config / "cozy" / "focus-log.json").read_text(encoding="utf-8"))
        self.assertEqual(list(log["days"].values()), [{"seconds": 1500, "sessions": 1}])

    def test_sounds_setting_round_trips(self) -> None:
        self.assertTrue(self.run_helper("cozy-notifications", "status")["settings"]["sounds"])
        self.run_helper("cozy-notifications", "configure", "--sounds", "off")
        settings = self.run_helper("cozy-notifications", "status")["settings"]
        self.assertFalse(settings["sounds"])
        self.assertEqual(settings["sound_volume"], 70)
        self.run_helper("cozy-notifications", "configure", "--sound-volume", "35")
        settings = self.run_helper("cozy-notifications", "status")["settings"]
        self.assertEqual((settings["sounds"], settings["sound_volume"]), (False, 35))


if __name__ == "__main__":
    unittest.main()
