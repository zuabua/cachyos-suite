from __future__ import annotations

import json
import os
import subprocess
import tempfile
import unittest
from pathlib import Path


PROJECT_ROOT = Path(__file__).resolve().parents[1]
BIN = PROJECT_ROOT / "bin"


class DisplayModeTests(unittest.TestCase):
    MONITORS = [
        {
            "name": "DP-1",
            "width": 2560,
            "height": 1440,
            "refreshRate": 165.0,
            "availableModes": ["2560x1440@165.00Hz", "2560x1440@60.00Hz"],
        },
        {
            "name": "HDMI-A-1",
            "width": 3840,
            "height": 2160,
            "refreshRate": 120.0,
            "availableModes": ["3840x2160@120.00Hz", "3840x2160@60.00Hz"],
        },
    ]

    def setUp(self) -> None:
        self.temporary = tempfile.TemporaryDirectory()
        self.root = Path(self.temporary.name)
        backend = self.root / "hyprctl-fixture"
        backend.write_text(
            "#!/bin/sh\nprintf '%s\\n' '" + json.dumps(self.MONITORS) + "'\n",
            encoding="utf-8",
        )
        backend.chmod(0o700)
        self.environment = {
            **os.environ,
            "XDG_CONFIG_HOME": str(self.root / "config"),
            "XDG_RUNTIME_DIR": str(self.root / "runtime"),
            "COZY_HYPRCTL_COMMAND": str(backend),
        }

    def tearDown(self) -> None:
        self.temporary.cleanup()

    def run_display(self, *arguments: str) -> subprocess.CompletedProcess[str]:
        return subprocess.run(
            [str(BIN / "cozy-display"), *arguments],
            env=self.environment,
            text=True,
            capture_output=True,
            check=False,
            timeout=10,
        )

    def test_dry_run_keeps_independent_modes_and_uses_selected_geometry(self) -> None:
        result = self.run_display(
            "preview",
            "--primary", "DP-1",
            "--secondary", "HDMI-A-1",
            "--primary-mode", "2560x1440@165.00Hz",
            "--secondary-mode", "3840x2160@60.00Hz",
            "--primary-scale", "1",
            "--secondary-scale", "2",
            "--placement", "left",
            "--dry-run",
        )
        self.assertEqual(result.returncode, 0, result.stderr)
        value = json.loads(result.stdout)
        self.assertEqual(value["primary_mode"], "2560x1440@165.00Hz")
        self.assertEqual(value["secondary_mode"], "3840x2160@60.00Hz")
        self.assertEqual(value["secondary_position"], "-1920x0")

    def test_preview_rejects_a_mode_not_reported_for_that_output(self) -> None:
        result = self.run_display(
            "preview", "--primary", "DP-1",
            "--primary-mode", "3840x2160@120.00Hz", "--dry-run",
        )
        self.assertEqual(result.returncode, 2)
        self.assertIn("primary display mode is no longer available", result.stderr)

    def test_settings_and_first_run_offer_per_output_mode_controls(self) -> None:
        components = PROJECT_ROOT / "config" / "quickshell" / "components"
        controller = (components / "SetupController.qml").read_text(encoding="utf-8")
        settings = (components / "CozySettingsOverlay.qml").read_text(encoding="utf-8")
        onboarding = (components / "OnboardingOverlay.qml").read_text(encoding="utf-8")

        self.assertIn('"--primary-mode", root.primaryMode', controller)
        self.assertIn('"--secondary-mode", root.secondaryMode', controller)
        self.assertIn('text: "Primary resolution"', settings)
        self.assertIn('text: "Secondary refresh rate"', settings)
        self.assertIn('onChosen: root.setupController.secondaryScale = modelData', settings)
        self.assertIn('"Preview display setup"', onboarding)
        self.assertIn('root.controller.secondaryMode = modelData.mode', onboarding)


if __name__ == "__main__":
    unittest.main()
