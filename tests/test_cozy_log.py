from __future__ import annotations

import json
import multiprocessing
import stat
import sys
import tempfile
import unittest
from pathlib import Path


PROJECT_ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(PROJECT_ROOT / "bin"))

from cozy_log import EventLog  # noqa: E402


def record_events(path: str, iterations: int) -> None:
    event_log = EventLog(Path(path), max_events=512)
    for _ in range(iterations):
        event_log.record("bar", "layout_saved", outcome="success")


class EventLogTests(unittest.TestCase):
    def setUp(self) -> None:
        self.temporary = tempfile.TemporaryDirectory()
        self.root = Path(self.temporary.name) / "private"
        self.path = self.root / "events.json"

    def tearDown(self) -> None:
        self.temporary.cleanup()

    def test_record_has_only_the_fixed_safe_schema_and_private_modes(self) -> None:
        event_log = EventLog(self.path, clock=lambda: 1000)
        event_log.record(
            "battery", "warning_raised", severity="warning", outcome="low", code=0
        )
        stored = json.loads(self.path.read_text(encoding="utf-8"))
        self.assertEqual(stored, {"version": 1, "events": [{
            "at": 1000,
            "severity": "warning",
            "component": "battery",
            "event": "warning_raised",
            "outcome": "low",
            "code": 0,
        }]})
        self.assertEqual(stat.S_IMODE(self.root.stat().st_mode), 0o700)
        self.assertEqual(stat.S_IMODE(self.path.stat().st_mode), 0o600)

    def test_arbitrary_event_names_and_metadata_cannot_be_recorded(self) -> None:
        event_log = EventLog(self.path)
        with self.assertRaises(ValueError):
            event_log.record("bar", "private_filename")
        with self.assertRaises(TypeError):
            event_log.record("bar", "layout_saved", message="private")  # type: ignore[call-arg]

    def test_count_and_age_retention_are_bounded(self) -> None:
        now = [0.0]
        event_log = EventLog(
            self.path, max_events=3, retention_days=1, clock=lambda: now[0]
        )
        for timestamp in (1, 2, 3, 4):
            now[0] = float(timestamp)
            event_log.record("bar", "layout_saved")
        self.assertEqual([value["at"] for value in event_log.events()], [2, 3, 4])
        now[0] = 90000
        self.assertEqual(event_log.events(), [])

    def test_summary_is_aggregate_and_content_free(self) -> None:
        event_log = EventLog(self.path, clock=lambda: 1000)
        event_log.record("bar", "layout_saved", outcome="success")
        summary = event_log.summary()
        self.assertEqual(summary["total"], 1)
        self.assertEqual(summary["by_component"], {"bar": 1})
        self.assertEqual(summary["latest_event"], "bar.layout_saved")
        self.assertNotIn("events", summary)

    def test_forgiving_read_drops_unknown_fields_and_invalid_records(self) -> None:
        self.root.mkdir(parents=True)
        self.path.write_text(json.dumps({"version": 1, "events": [
            {"at": 1000, "severity": "info", "component": "bar",
             "event": "layout_saved", "message": "must disappear"},
            {"at": 1000, "severity": "info", "component": "Private Value",
             "event": "layout_saved"},
            {"at": 1000, "severity": "info", "component": "bar",
             "event": "unknown_but_well_formed"},
        ]}), encoding="utf-8")
        values = EventLog(self.path, clock=lambda: 1000).events()
        self.assertEqual(values, [{
            "at": 1000, "severity": "info", "component": "bar",
            "event": "layout_saved",
        }])
        self.assertNotIn("must disappear", json.dumps(values))

    def test_concurrent_records_do_not_lose_events(self) -> None:
        context = multiprocessing.get_context("fork")
        processes = [
            context.Process(target=record_events, args=(str(self.path), 25))
            for _ in range(4)
        ]
        for process in processes:
            process.start()
        for process in processes:
            process.join(10)
            self.assertEqual(process.exitcode, 0)
        self.assertEqual(len(EventLog(self.path, max_events=512).events()), 100)


if __name__ == "__main__":
    unittest.main()
