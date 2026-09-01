from __future__ import annotations

import unittest
from pathlib import Path


PROJECT_ROOT = Path(__file__).resolve().parents[1]


class WallpaperSurfaceTests(unittest.TestCase):
    def test_builtin_decoration_does_not_tint_loaded_wallpaper(self) -> None:
        wallpaper = (
            PROJECT_ROOT / "config/quickshell/components/Wallpaper.qml"
        ).read_text(encoding="utf-8")

        self.assertIn("visible: selectedWallpaper.status !== Image.Ready", wallpaper)
        self.assertIn("opacity: status === Image.Ready ? 1 : 0", wallpaper)


if __name__ == "__main__":
    unittest.main()
