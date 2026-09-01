from __future__ import annotations

import json
import multiprocessing
import os
import stat
import sys
import tempfile
import unittest
from pathlib import Path


PROJECT_ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(PROJECT_ROOT / "bin"))

from cozy_state import JsonStore, StateError, atomic_write_json  # noqa: E402


def increment_store(path: str, iterations: int) -> None:
    store = JsonStore(Path(path), lambda: {"version": 1, "count": 0})
    for _ in range(iterations):
        store.update(lambda value: value.update(count=int(value["count"]) + 1))


class JsonStoreTests(unittest.TestCase):
    def setUp(self) -> None:
        self.temporary = tempfile.TemporaryDirectory()
        self.root = Path(self.temporary.name) / "private"
        self.path = self.root / "state.json"

    def tearDown(self) -> None:
        self.temporary.cleanup()

    def test_missing_state_returns_an_independent_default(self) -> None:
        store = JsonStore(self.path, lambda: {"version": 1, "items": []})
        first = store.read()
        first["items"].append("changed")
        self.assertEqual(store.read()["items"], [])

    def test_atomic_write_enforces_private_modes(self) -> None:
        atomic_write_json(self.path, {"version": 1, "name": "cozy"})
        self.assertEqual(stat.S_IMODE(self.root.stat().st_mode), 0o700)
        self.assertEqual(stat.S_IMODE(self.path.stat().st_mode), 0o600)
        self.assertEqual(json.loads(self.path.read_text()), {"version": 1, "name": "cozy"})

    def test_strict_errors_do_not_expose_file_contents(self) -> None:
        self.root.mkdir(parents=True)
        self.path.write_text('{"secret":"do-not-report"', encoding="utf-8")
        store = JsonStore(self.path, lambda: {}, strict=True)
        with self.assertRaises(StateError) as caught:
            store.read()
        self.assertNotIn("do-not-report", str(caught.exception))

    def test_forgiving_store_uses_default_for_corruption(self) -> None:
        self.root.mkdir(parents=True)
        self.path.write_text("not-json", encoding="utf-8")
        store = JsonStore(self.path, lambda: {"version": 1, "safe": True})
        self.assertEqual(store.read(), {"version": 1, "safe": True})

    def test_version_migration_is_ordered_and_future_state_is_rejected(self) -> None:
        self.root.mkdir(parents=True)
        self.path.write_text('{"version":1,"old":4}', encoding="utf-8")
        store = JsonStore(
            self.path,
            lambda: {"version": 2, "value": 0},
            strict=True,
            current_version=2,
            migrations={1: lambda value: {"version": 2, "value": value["old"]}},
        )
        self.assertEqual(store.read(), {"version": 2, "value": 4})
        self.path.write_text('{"version":3}', encoding="utf-8")
        with self.assertRaises(StateError):
            store.read()

    def test_failed_serialization_preserves_previous_state(self) -> None:
        atomic_write_json(self.path, {"version": 1, "value": "original"})
        with self.assertRaises(StateError):
            atomic_write_json(self.path, {"invalid": object()})
        self.assertEqual(json.loads(self.path.read_text())["value"], "original")
        self.assertEqual(list(self.root.glob(".state.json.*")), [])

    def test_concurrent_updates_do_not_lose_writes(self) -> None:
        context = multiprocessing.get_context("fork")
        processes = [
            context.Process(target=increment_store, args=(str(self.path), 30))
            for _ in range(6)
        ]
        for process in processes:
            process.start()
        for process in processes:
            process.join(10)
            self.assertEqual(process.exitcode, 0)
        state = JsonStore(self.path, lambda: {"version": 1, "count": 0}).read()
        self.assertEqual(state["count"], 180)


if __name__ == "__main__":
    unittest.main()
