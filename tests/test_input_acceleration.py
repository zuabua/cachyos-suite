from __future__ import annotations

import json
import os
import subprocess
import tempfile
import unittest
from pathlib import Path


PROJECT_ROOT = Path(__file__).resolve().parents[1]
BIN = PROJECT_ROOT / "bin"


class InputAccelerationTests(unittest.TestCase):
    def test_acceleration_toggle_persists_and_is_exposed_to_hyprland(self) -> None:
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            config = root / "config" / "cozy"
            config.mkdir(parents=True)
            host = root / "host.env"
            host.write_text("COZY_KB_LAYOUT=dk\nCOZY_POINTER_SENSITIVITY=0\n", encoding="utf-8")
            (config / "host.env").symlink_to(host)
            backend = root / "hyprctl-fixture"
            backend.write_text(
                "#!/bin/sh\n"
                "if [ \"$2\" = devices ]; then "
                "printf '%s\\n' '{\"keyboards\":[],\"mice\":[],\"touch\":[]}'; fi\n",
                encoding="utf-8",
            )
            backend.chmod(0o700)
            environment = {
                **os.environ,
                "XDG_CONFIG_HOME": str(root / "config"),
                "COZY_HYPRCTL_COMMAND": str(backend),
            }

            result = subprocess.run(
                [str(BIN / "cozy-input"), "save", "--layout", "dk",
                 "--sensitivity", "0", "--no-acceleration",
                 "--natural-scroll", "--tap-to-click"],
                env=environment, text=True, capture_output=True, check=False, timeout=10,
            )
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertFalse(json.loads(result.stdout)["acceleration"])
            self.assertIn("COZY_POINTER_ACCELERATION=false", host.read_text(encoding="utf-8"))

        hypr_input = (PROJECT_ROOT / "config/hypr/modules/input.lua").read_text(encoding="utf-8")
        self.assertIn('and "adaptive" or "flat"', hypr_input)
        controller = (PROJECT_ROOT / "config/quickshell/components/InputController.qml").read_text(encoding="utf-8")
        settings = (PROJECT_ROOT / "config/quickshell/components/CozySettingsOverlay.qml").read_text(encoding="utf-8")
        self.assertIn('"--no-acceleration"', controller)
        self.assertIn('title: "Mouse acceleration"', settings)


if __name__ == "__main__":
    unittest.main()
