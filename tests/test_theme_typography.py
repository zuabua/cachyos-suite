from __future__ import annotations

import json
import os
import re
import subprocess
import tempfile
import unittest
from pathlib import Path


PROJECT_ROOT = Path(__file__).resolve().parents[1]
THEME_HELPER = PROJECT_ROOT / "bin" / "cozy-theme"
STYLE_DIR = PROJECT_ROOT / "styles"


class ThemeTypographyTests(unittest.TestCase):
    def setUp(self) -> None:
        self.temporary = tempfile.TemporaryDirectory()
        self.root = Path(self.temporary.name)
        self.environment = {
            **os.environ,
            "XDG_CONFIG_HOME": str(self.root / "config"),
            "COZY_THEME_NO_RELOAD": "1",
        }

    def tearDown(self) -> None:
        self.temporary.cleanup()

    def run_theme(self, *arguments: str) -> subprocess.CompletedProcess[str]:
        return subprocess.run(
            [str(THEME_HELPER), *arguments], env=self.environment,
            text=True, capture_output=True, check=False, timeout=30,
        )

    @property
    def generated(self) -> Path:
        return self.root / "config" / "cozy" / "generated"

    def test_every_builtin_style_generates_matching_application_typography(self) -> None:
        initial = self.run_theme("apply")
        self.assertEqual(initial.returncode, 0, initial.stderr)
        for style_id in ("cozy", "clean", "soft", "still"):
            with self.subTest(style=style_id):
                result = self.run_theme("style", style_id)
                self.assertEqual(result.returncode, 0, result.stderr)
                style = json.loads(result.stdout)
                tokens = style["tokens"]
                self.assertIn(tokens["fontScale"], range(90, 111))
                kitty = (self.generated / "kitty-font.conf").read_text(encoding="utf-8")
                gtk = (self.generated / "gtk-typography.css").read_text(encoding="utf-8")
                lock = (self.generated / "hyprlock-style.conf").read_text(encoding="utf-8")
                sddm = (self.generated / "sddm-theme.conf").read_text(encoding="utf-8")
                fuzzel = (self.generated / "fuzzel.ini").read_text(encoding="utf-8")
                self.assertIn(f"font_family {tokens['terminalFamily']}", kitty)
                self.assertIn(f'font-family: "{tokens["fontFamily"]}"', gtk)
                self.assertIn(f"$cozyFont = {tokens['fontFamily']}", lock)
                self.assertIn(f"$cozyMonoFont = {tokens['monoFamily']}", lock)
                self.assertIn(f"$cozyRadiusLarge = {tokens['radiusLarge']}", lock)
                self.assertIn("$cozyDotsRounding = -1", lock)
                self.assertIn(f"Font={tokens['fontFamily']}", sddm)
                self.assertIn(f"MonoFont={tokens['monoFamily']}", sddm)
                self.assertIn(f"font={tokens['fontFamily']}:", fuzzel)
                self.assertIn(f"radius={tokens['radiusMedium']}", fuzzel)
                self.assertIn(f"selection-radius={tokens['radiusSmall']}", fuzzel)
                checked = subprocess.run(
                    ["fuzzel", "--config", str(self.generated / "fuzzel.ini"), "--check-config"],
                    text=True, capture_output=True, check=False, timeout=10,
                )
                self.assertEqual(checked.returncode, 0, checked.stderr)
                self.assertIn(f"RadiusLarge={tokens['radiusLarge']}", sddm)
                self.assertIn(
                    f"Angular={str(tokens['monochromeBar']).lower()}", sddm
                )
                self.assertRegex(
                    sddm,
                    rf"(?m)^Surface=#{tokens['surfaceAlpha']}[0-9a-f]{{6}}$",
                )

    def test_authentication_screens_consume_generated_style_geometry(self) -> None:
        lockscreen = (PROJECT_ROOT / "config" / "hypr" / "hyprlock.conf").read_text(
            encoding="utf-8"
        )
        greeter = (PROJECT_ROOT / "config" / "sddm" / "cozy" / "Main.qml").read_text(
            encoding="utf-8"
        )
        for token in ("cozyRadiusLarge", "cozyRadiusMedium", "cozyLockSurface"):
            self.assertIn(token, lockscreen)
        self.assertIn("path = screenshot", lockscreen)
        self.assertIn("immediate_render = false", lockscreen)
        self.assertIn("no_fade_out = true", lockscreen)
        self.assertIn("screencopy_mode = 1", lockscreen)
        for token in ("config.RadiusLarge", "config.RadiusMedium", "config.Angular"):
            self.assertIn(token, greeter)
        self.assertIn("sessionModel.lastIndex", greeter)
        self.assertNotIn("QQC2.ComboBox", greeter)

    def test_top_bar_pills_do_not_open_hover_tooltips(self) -> None:
        components = PROJECT_ROOT / "config" / "quickshell" / "components"
        for name in ("StatusPill.qml", "BatteryPill.qml", "ActiveApplicationPill.qml"):
            with self.subTest(component=name):
                source = (components / name).read_text(encoding="utf-8")
                self.assertNotIn("ToolTip.", source)

    def test_legacy_personal_style_receives_safe_typography_defaults(self) -> None:
        style = json.loads((STYLE_DIR / "cozy.json").read_text(encoding="utf-8"))
        style["id"] = "legacy-style"
        style["name"] = "Legacy Style"
        for token in (
            "fontScale", "barFontScale", "bodyWeight", "mediumWeight",
            "strongWeight", "headingWeight"
        ):
            style["tokens"].pop(token, None)
        style["tokens"].pop("terminalFamily")
        source = self.root / "legacy.json"
        source.write_text(json.dumps(style), encoding="utf-8")
        imported = self.run_theme("style-import", str(source))
        self.assertEqual(imported.returncode, 0, imported.stderr)
        normalized = json.loads(imported.stdout)["tokens"]
        self.assertEqual(normalized["fontScale"], 100)
        self.assertEqual(normalized["barFontScale"], 100)
        self.assertEqual(normalized["barTextOverride"], "")
        self.assertEqual(normalized["bodyWeight"], 400)
        self.assertEqual(normalized["headingWeight"], 600)
        self.assertEqual(normalized["terminalFamily"], normalized["monoFamily"])

    def test_font_names_cannot_inject_generated_configuration(self) -> None:
        style = json.loads((STYLE_DIR / "cozy.json").read_text(encoding="utf-8"))
        style["id"] = "unsafe-font"
        style["tokens"]["fontFamily"] = 'Fira Sans"; color: red'
        source = self.root / "unsafe.json"
        source.write_text(json.dumps(style), encoding="utf-8")
        result = self.run_theme("style-import", str(source))
        self.assertEqual(result.returncode, 2)
        self.assertIn("invalid fontFamily", result.stderr)
        self.assertNotIn("color: red", "".join(
            path.read_text(encoding="utf-8", errors="replace")
            for path in self.generated.glob("*") if path.is_file()
        ))

    def test_generated_typography_is_linked_beside_each_gtk_stylesheet(self) -> None:
        bootstrap = (PROJECT_ROOT / "install" / "bootstrap.sh").read_text(
            encoding="utf-8"
        )
        doctor = (PROJECT_ROOT / "install" / "doctor.sh").read_text(
            encoding="utf-8"
        )
        for version in ("3.0", "4.0"):
            expected = f'${{CONFIG_ROOT}}/gtk-{version}/gtk-typography.css'
            self.assertIn(expected, bootstrap)
            self.assertIn(f'/gtk-{version}/gtk-typography.css"', doctor)
        self.assertIn('${CONFIG_ROOT}/fuzzel/fuzzel.ini', bootstrap)
        self.assertIn('/fuzzel/fuzzel.ini"', doctor)

    def test_p10k_recoloring_preserves_multibyte_git_status_symbols(self) -> None:
        result = self.run_theme("apply")
        self.assertEqual(result.returncode, 0, result.stderr)
        adapter = self.generated / "p10k-colors.zsh"
        script = (
            "my_git_formatter() { local color='%76F'; print -rn -- '⇡'; }\n"
            f"source {adapter}\n"
            "my_git_formatter\n"
        )
        rendered = subprocess.run(
            ["zsh", "-f", "-c", script],
            text=True, capture_output=True, check=False, timeout=10,
        )
        self.assertEqual(rendered.returncode, 0, rendered.stderr)
        self.assertEqual(rendered.stdout, "⇡")

    def test_emoji_picker_is_installed_and_bound(self) -> None:
        packages = (PROJECT_ROOT / "packages" / "core.txt").read_text(encoding="utf-8")
        bindings = (
            PROJECT_ROOT / "config" / "hypr" / "modules" / "bindings.lua"
        ).read_text(encoding="utf-8")
        for package in ("rofimoji", "fuzzel", "wtype", "noto-fonts-emoji"):
            self.assertRegex(packages, rf"(?m)^{re.escape(package)}$")
        self.assertIn('mod .. " + period"', bindings)
        self.assertIn("rofimoji --selector fuzzel --action type --typer wtype", bindings)

    def test_thunar_thumbnailer_and_image_viewer_are_desktop_defaults(self) -> None:
        packages = (PROJECT_ROOT / "packages" / "core.txt").read_text(encoding="utf-8")
        bootstrap = (PROJECT_ROOT / "install" / "bootstrap.sh").read_text(
            encoding="utf-8"
        )
        self.assertRegex(packages, r"(?m)^tumbler$")
        self.assertRegex(packages, r"(?m)^ristretto$")
        self.assertIn("org.xfce.ristretto.desktop", bootstrap)
        for mime in ("image/png", "image/jpeg", "image/webp", "image/gif", "image/avif", "image/svg+xml"):
            self.assertIn(mime, bootstrap)

    def test_thunar_has_native_archive_integration(self) -> None:
        packages = (PROJECT_ROOT / "packages" / "core.txt").read_text(encoding="utf-8")
        self.assertRegex(packages, r"(?m)^thunar-archive-plugin$")
        self.assertRegex(packages, r"(?m)^xarchiver$")

    def test_shell_text_uses_style_scaled_sizes_and_weights(self) -> None:
        components = PROJECT_ROOT / "config" / "quickshell" / "components"
        source = "\n".join(
            path.read_text(encoding="utf-8") for path in components.glob("*.qml")
        )
        self.assertIsNone(re.search(r"font\.pixelSize:\s*\d", source))
        self.assertIsNone(re.search(r"Font\.(?:Normal|Medium|DemiBold|Bold)", source))
        self.assertGreaterEqual(source.count("Theme.fontSize("), 300)
        self.assertGreaterEqual(source.count("Theme.strongWeight"), 50)
        self.assertGreaterEqual(source.count("Theme.bodyWeight"), 180)

    def test_still_uses_a_crisper_theme_specific_bar_profile(self) -> None:
        still = json.loads((STYLE_DIR / "still.json").read_text(encoding="utf-8"))
        self.assertEqual(still["tokens"]["barFontScale"], 112)
        self.assertEqual(still["tokens"]["barTextOverride"], "#182124")
        bar_files = (
            "WorkspacePill.qml", "ClockPill.qml", "MediaPill.qml",
            "ActiveApplicationPill.qml", "AudioPill.qml", "BatteryPill.qml",
        )
        source = "\n".join(
            (PROJECT_ROOT / "config" / "quickshell" / "components" / name)
            .read_text(encoding="utf-8") for name in bar_files
        )
        self.assertGreaterEqual(source.count("Theme.barFontSize("), 7)


if __name__ == "__main__":
    unittest.main()
