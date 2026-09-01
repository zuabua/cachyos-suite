from __future__ import annotations

import unittest
from pathlib import Path


PROJECT_ROOT = Path(__file__).resolve().parents[1]
COMPONENTS = PROJECT_ROOT / "config" / "quickshell" / "components"


class AccessibilityPolishTests(unittest.TestCase):
    def source(self, name: str) -> str:
        return (COMPONENTS / name).read_text(encoding="utf-8")

    def test_shared_actions_support_tab_keyboard_and_accessibility_activation(self) -> None:
        for name in (
            "ActionButton.qml",
            "SettingsToggle.qml",
            "SettingsNavItem.qml",
            "ConfirmationAction.qml",
            "StatusPill.qml",
            "QuickSettingTile.qml",
        ):
            with self.subTest(component=name):
                source = self.source(name)
                self.assertIn("activeFocusOnTab", source)
                self.assertIn("Accessible.role", source)
                self.assertTrue(
                    "Accessible.onPressAction" in source
                    or "Accessible.onToggleAction" in source
                )
                self.assertIn("Keys.onPressed", source)

    def test_primary_shell_surfaces_have_a_global_escape_path(self) -> None:
        for name in (
            "LauncherOverlay.qml",
            "ClipboardOverlay.qml",
            "InboxOverlay.qml",
            "KeybindOverlay.qml",
            "WallpaperOverlay.qml",
            "CozySettingsOverlay.qml",
            "AudioPopover.qml",
            "MediaPopover.qml",
            "QuickSettingsPopover.qml",
        ):
            with self.subTest(component=name):
                source = self.source(name)
                self.assertIn('sequence: "Escape"', source)

    def test_quick_theme_selector_scrolls_with_pointer_and_touchpad(self) -> None:
        quick_settings = self.source("QuickSettingsPopover.qml")
        self.assertIn("id: themeFlickable", quick_settings)
        self.assertIn("contentHeight: themeOptions.implicitHeight", quick_settings)
        self.assertIn("ScrollBar.vertical: ScrollBar", quick_settings)
        self.assertIn("themeFlickable.contentY = Math.max", quick_settings)

    def test_settings_enters_with_search_focus_and_explains_disabled_controls(self) -> None:
        settings = self.source("CozySettingsOverlay.qml")
        self.assertIn("settingsSearch.forceActiveFocus", settings)
        action = self.source("ActionButton.qml")
        toggle = self.source("SettingsToggle.qml")
        self.assertIn("unavailableReason", action)
        self.assertIn("unavailableReason", toggle)
        self.assertIn("ToolTip.visible", action)
        self.assertIn("ToolTip.visible", toggle)

    def test_floating_bar_contrast_is_resolved_and_forwarded_per_monitor(self) -> None:
        bar = self.source("Bar.qml")
        self.assertIn("wallpaperController.toneFor(modelData.name)", bar)
        self.assertIn("barLayoutController.contrastFor(layoutTarget)", bar)
        self.assertGreaterEqual(bar.count("barTextColor: bar.resolvedBarText"), 9)
        settings = self.source("CozySettingsOverlay.qml")
        self.assertIn('title: "Floating bar contrast"', settings)
        self.assertIn('setContrast("primary"', settings)
        self.assertIn('setContrast("secondary"', settings)

    def test_still_marks_the_active_workspace_with_resolved_bar_color(self) -> None:
        workspace = self.source("WorkspacePill.qml")
        self.assertIn("visible: !Theme.monochromeBar || !root.active", workspace)
        self.assertIn("visible: Theme.monochromeBar && root.active", workspace)
        self.assertIn("color: root.barTextColor", workspace)

    def test_removable_storage_is_wired_through_quick_settings(self) -> None:
        shell = (PROJECT_ROOT / "config" / "quickshell" / "shell.qml").read_text(
            encoding="utf-8"
        )
        bar = self.source("Bar.qml")
        quick_settings = self.source("QuickSettingsPopover.qml")
        controller = self.source("StorageController.qml")
        self.assertIn("StorageController {", shell)
        self.assertIn("storageController: storageController", shell)
        self.assertIn("required property var storageController", bar)
        self.assertIn('title: "Storage"', quick_settings)
        self.assertIn('id: storagePage', quick_settings)
        self.assertIn('title: "Mount automatically"', quick_settings)
        self.assertIn('["eject", root.busyDevice]', controller)
        self.assertIn('stdinEnabled: true', controller)
        self.assertIn('["unlock", root.busyDevice, "--open"]', controller)
        self.assertIn('echoMode: TextInput.Password', quick_settings)
        self.assertIn('onUnlockRequested: root.beginStorageUnlock(modelData)', quick_settings)
        self.assertIn('signal unlockRequested()', self.source("StorageDeviceRow.qml"))
        self.assertIn('model: root.storageController.phones', quick_settings)
        self.assertIn('onOpenRequested: root.storageController.openPhone(modelData)', quick_settings)
        self.assertIn('PhoneDeviceRow {', quick_settings)
        self.assertIn('signal openRequested()', self.source("PhoneDeviceRow.qml"))
        self.assertIn('else if (page === "storage")', bar)

    def test_wallpaper_picker_reconciles_files_and_monitor_identity(self) -> None:
        controller = self.source("WallpaperController.qml")
        overlay = self.source("WallpaperOverlay.qml")
        self.assertIn('[root.helperPath, "reconcile"]', controller)
        self.assertIn('property string selectedMonitorName', overlay)
        self.assertIn('root.reconcileScreens()', overlay)
        self.assertIn('root.controller.refreshCatalog()', overlay)
        self.assertIn('root.controller.refreshSelections()', overlay)
        self.assertIn('saved wallpaper is kept for reconnection', overlay)
        self.assertIn("point.x < drawer.x", overlay)
        self.assertIn("point.y > drawer.y + drawer.height", overlay)

    def test_doctor_accepts_the_current_bar_schema(self) -> None:
        doctor = (PROJECT_ROOT / "install" / "doctor.sh").read_text(
            encoding="utf-8"
        )
        self.assertIn(".version == 3", doctor)


if __name__ == "__main__":
    unittest.main()
