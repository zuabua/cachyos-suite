from __future__ import annotations

import unittest
from pathlib import Path


PROJECT_ROOT = Path(__file__).resolve().parents[1]


class BinDocumentationTests(unittest.TestCase):
    def test_every_bin_file_is_linked_and_described(self) -> None:
        document = (PROJECT_ROOT / "docs" / "BIN_REFERENCE.md").read_text(
            encoding="utf-8"
        )
        files = sorted(
            path.name for path in (PROJECT_ROOT / "bin").iterdir() if path.is_file()
        )
        self.assertEqual(len(files), 40)
        for name in files:
            with self.subTest(file=name):
                self.assertIn(f"[`{name}`](../bin/{name})", document)

    def test_reference_explains_state_and_safety_conventions(self) -> None:
        document = (PROJECT_ROOT / "docs" / "BIN_REFERENCE.md").read_text(
            encoding="utf-8"
        )
        normalized = " ".join(document.split())
        for concept in (
            "standard input",
            "~/.config/cozy/",
            "~/.local/state/cozy-desktop/",
            "Shared Python modules",
            "do not install or download Python packages",
        ):
            self.assertIn(concept, normalized)
