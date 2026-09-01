from __future__ import annotations

import unittest
from pathlib import Path


PROJECT_ROOT = Path(__file__).resolve().parents[1]
COMPONENTS = PROJECT_ROOT / "config" / "quickshell" / "components"


class BackupSettingsTests(unittest.TestCase):
    def source(self, name: str) -> str:
        return (COMPONENTS / name).read_text(encoding="utf-8")

    def test_shared_controller_is_wired_to_settings_and_launcher(self) -> None:
        shell = (PROJECT_ROOT / "config" / "quickshell" / "shell.qml").read_text(
            encoding="utf-8"
        )
        bar = self.source("Bar.qml")
        settings = self.source("CozySettingsOverlay.qml")
        launcher = self.source("LauncherOverlay.qml")
        self.assertIn("BackupController {", shell)
        self.assertIn("backupController: backupController", shell)
        self.assertIn("required property var backupController", bar)
        self.assertIn("backupController: bar.backupController", bar)
        self.assertIn('{ "id": "backup",', settings)
        self.assertIn('root.selectedPage === "backup" ? backupPage', settings)
        self.assertIn('"page": "backup"', launcher)
        launcher_helper = (PROJECT_ROOT / "bin" / "cozy-launcher").read_text(
            encoding="utf-8"
        )
        self.assertIn('"gaming", "backup",', launcher_helper)

    def test_setup_secrets_use_stdin_and_are_cleared_after_acceptance(self) -> None:
        controller = self.source("BackupController.qml")
        page = self.source("BackupSettingsPage.qml")
        helper = self.source("HelperCommand.qml")
        self.assertIn("stdinEnabled: true", controller)
        self.assertIn("JSON.stringify(payload)", controller)
        self.assertNotIn("applicationKey]", controller)
        self.assertIn("signal secretsAccepted()", controller)
        self.assertIn("function onSecretsAccepted() { root.clearSecrets(); }", page)
        self.assertIn('applicationKeyField.text = ""', page)
        self.assertIn('repositoryPasswordField.text = ""', page)
        self.assertIn('function finish(exitCode) {\n        root.pendingInput = "";', helper)
        self.assertGreaterEqual(page.count("echoMode: TextInput.Password"), 2)

    def test_page_exposes_create_connect_recovery_and_explicit_sources(self) -> None:
        controller = self.source("BackupController.qml")
        page = self.source("BackupSettingsPage.qml")
        for text in ("Create new", "Connect existing", "Recovery file"):
            self.assertIn(text, page)
        self.assertIn('["setup", "--recovery-file", recoveryFile]', controller)
        self.assertIn('["connect", "--recovery-file", path]', controller)
        self.assertIn('["source", "add", path]', controller)
        self.assertIn('["source", "remove", path]', controller)
        self.assertIn("No folders selected. Cozy will not guess or create any.", page)
        self.assertIn("root.controller.availableSourceCount > 0", page)

    def test_snapshot_browser_preserves_exact_restore_policy(self) -> None:
        controller = self.source("BackupController.qml")
        page = self.source("BackupSettingsPage.qml")
        self.assertIn('contentsCommand.execute(["files", snapshotId])', controller)
        self.assertIn('argumentsValue.push("--include", path)', controller)
        self.assertIn('argumentsValue.push("--all")', controller)
        self.assertIn('argumentsValue.push("--conflict", conflict)', controller)
        self.assertIn('argumentsValue.push("--to-home")', controller)
        self.assertIn('argumentsValue.push("--target-root", targetRoot)', controller)
        self.assertIn("function toggleRestoreSelection(path)", page)
        self.assertIn("!value.startsWith(prefix) && !path.startsWith(valuePrefix)", page)
        self.assertIn("Accessible.role: Accessible.CheckBox", page)
        self.assertIn('property string conflictPolicy: "fail"', page)
        self.assertIn('property bool restoreFullSnapshot: false', page)
        self.assertIn('label: "Full snapshot"', page)
        self.assertIn('function selectFullSnapshot()', page)
        self.assertIn('root.controller.progress.phase === "placing"', page)
        self.assertIn('"Placing restored files"', page)
        self.assertIn('"Downloading snapshot"', page)
        self.assertIn('id: restoreProgressFill', page)
        self.assertIn('color: Theme.withAlpha(Theme.accent, "28")', page)
        self.assertIn('label: "Original home locations"', page)
        self.assertIn('label: "Another root"', page)
        self.assertIn('confirmationLabel: "confirm restore"', page)
        self.assertIn('width: (parent.width - Theme.spaceSm * 2) / 3\n                        label: "Replace collisions"', page)

    def test_schedule_and_progress_are_live_and_privacy_bounded(self) -> None:
        controller = self.source("BackupController.qml")
        page = self.source("BackupSettingsPage.qml")
        autostart = (
            PROJECT_ROOT / "config" / "hypr" / "modules" / "autostart.lua"
        ).read_text(encoding="utf-8")
        self.assertIn('["schedule", "set", frequency]', controller)
        self.assertIn('progressCommand.execute(["progress"])', controller)
        self.assertIn("interval: 1000", controller)
        self.assertIn('title: "Automatic backups"', page)
        for frequency in ("off", "hourly", "daily", "weekly"):
            self.assertIn(f'value: "{frequency}"', page)
        self.assertIn("progress.percentDone", page)
        self.assertIn("progress.filesDone", page)
        self.assertIn("progress.bytesDone", page)
        self.assertNotIn("current_files", controller)
        self.assertIn('helper_root .. "/cozy-protect"', autostart)

    def test_retention_requires_exact_preview_before_automatic_cleanup(self) -> None:
        controller = self.source("BackupController.qml")
        page = self.source("BackupSettingsPage.qml")
        self.assertIn('retentionPreviewCommand.execute(["retention", "preview"])', controller)
        self.assertIn('"--preview-token", root.retentionPlan.previewToken', controller)
        self.assertIn('["retention", "disable"]', controller)
        self.assertIn('title: "Snapshot retention"', page)
        for preset in ("Compact", "Balanced", "Extended"):
            self.assertIn(f'label: "{preset}"', page)
        self.assertIn('confirmationLabel: "confirm cleanup"', page)
        self.assertIn("root.controller.retentionPlan.remove", page)
        self.assertIn("No snapshots expire under this policy yet.", page)
        self.assertIn("Automatic cleanup is enabled after successful scheduled backups.", page)


if __name__ == "__main__":
    unittest.main()
