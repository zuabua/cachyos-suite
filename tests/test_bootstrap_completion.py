from __future__ import annotations

import unittest
from pathlib import Path


PROJECT_ROOT = Path(__file__).resolve().parents[1]


class BootstrapCompletionTests(unittest.TestCase):
    def test_live_idle_start_cannot_hang_installation(self) -> None:
        bootstrap = (PROJECT_ROOT / "install/bootstrap.sh").read_text(
            encoding="utf-8"
        )

        self.assertIn("Requesting Hypridle startup", bootstrap)
        self.assertIn("timeout --signal=TERM --kill-after=2s 8s", bootstrap)
        self.assertIn('"${LOCAL_BIN}/cozy-idle" start', bootstrap)
        self.assertIn("it will retry next login", bootstrap)
        self.assertLess(
            bootstrap.index('"${LOCAL_BIN}/cozy-idle" start'),
            bootstrap.index("Bootstrap complete."),
        )


if __name__ == "__main__":
    unittest.main()
