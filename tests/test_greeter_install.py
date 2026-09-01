from __future__ import annotations

import unittest
from pathlib import Path


PROJECT_ROOT = Path(__file__).resolve().parents[1]


class GreeterInstallTests(unittest.TestCase):
    def test_installer_enables_sddm_for_graphical_boot(self) -> None:
        installer = (PROJECT_ROOT / "install/install-greeter.sh").read_text(
            encoding="utf-8"
        )

        self.assertIn("hyprland-uwsm.desktop", installer)
        self.assertIn("run_root systemctl enable sddm.service", installer)
        self.assertIn("run_root systemctl set-default graphical.target", installer)
        self.assertNotIn("systemctl start sddm", installer)
        self.assertNotIn("systemctl restart sddm", installer)


if __name__ == "__main__":
    unittest.main()
