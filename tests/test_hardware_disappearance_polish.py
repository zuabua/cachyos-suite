from __future__ import annotations

import unittest
from pathlib import Path


PROJECT_ROOT = Path(__file__).resolve().parents[1]
COMPONENTS = PROJECT_ROOT / "config" / "quickshell" / "components"


class HardwareDisappearancePolishTests(unittest.TestCase):
    def source(self, name: str) -> str:
        return (COMPONENTS / name).read_text(encoding="utf-8")

    def test_audio_cancels_stale_switches_and_reports_fallbacks(self) -> None:
        audio = self.source("AudioPopover.qml")
        self.assertIn("function reconcilePendingAudio()", audio)
        self.assertIn("onOutputDevicesChanged: root.reconcilePendingAudio()", audio)
        self.assertIn("onInputDevicesChanged: root.reconcilePendingAudio()", audio)
        self.assertIn("disconnected before the output switch completed", audio)
        self.assertIn("Audio service reconnected", audio)
        self.assertIn("after the previous device disappeared", audio)

    def test_bluetooth_tracks_operations_by_stable_address(self) -> None:
        quick_settings = self.source("QuickSettingsPopover.qml")
        self.assertIn("property string pendingBluetoothAddress", quick_settings)
        self.assertIn("onBluetoothDevicesChanged", quick_settings)
        self.assertIn("function reconcileBluetoothOperation()", quick_settings)
        self.assertIn("function cancelVanishedBluetoothOperation(reason)", quick_settings)
        self.assertIn("Bluetooth turned off before the operation completed", quick_settings)
        self.assertIn("property var bluetoothDeviceOrder", quick_settings)
        self.assertIn("function rememberBluetoothDeviceOrder()", quick_settings)
        self.assertIn("const order = root.bluetoothDeviceOrder", quick_settings)
        self.assertIn("function beginBluetoothPostPairConnection(address, name)", quick_settings)
        self.assertIn("id: bluetoothConnectionVerifyTimer", quick_settings)
        self.assertIn("connected only briefly, then disconnected", quick_settings)
        self.assertIn("id: bluetoothPairTimeoutTimer", quick_settings)
        self.assertIn("Pairing timed out", quick_settings)
        self.assertIn("function verifyBluetoothPairState()", quick_settings)
        self.assertIn("id: bluetoothPairStateVerifyTimer", quick_settings)
        self.assertIn("did not remain paired", quick_settings)
        self.assertIn("function bluetoothOperationLabel(device)", quick_settings)
        self.assertIn('"Verifying connection…"', quick_settings)
        bluetooth_row = self.source("BluetoothDeviceRow.qml")
        self.assertIn('property string operationLabel: ""', bluetooth_row)
        self.assertIn("root.operationLabel.length === 0", bluetooth_row)
        self.assertIn("root.bluetoothAdapter.pairable = true", quick_settings)
        self.assertIn("root.bluetoothAdapter.pairable = false", quick_settings)
        self.assertIn("function trustAndConnectBluetoothDevice(address)", quick_settings)
        self.assertIn("device.trusted = true", quick_settings)
        paired_row = self.source("PairedBluetoothRow.qml")
        self.assertIn("signal connectionRequested()", paired_row)
        self.assertIn('root.device.connected ? "disconnect" : "connect"', paired_row)
        self.assertIn("onConnectionRequested: root.activateBluetoothDevice(modelData)", quick_settings)

    def test_storage_reconciles_expected_and_unexpected_removal(self) -> None:
        storage = self.source("StorageController.qml")
        self.assertIn("property var previousVolumes", storage)
        self.assertIn("function reconcileVolumes(nextVolumes)", storage)
        self.assertIn("property string expectedRemovalParent", storage)
        self.assertIn("handledDisappearanceDevice", storage)
        self.assertIn("disconnected before Cozy could", storage)
        self.assertIn("function reconcilePhones(nextPhones)", storage)
        self.assertIn("handledPhoneDisappearanceId", storage)
        self.assertIn("disconnected before Cozy could open it", storage)
        helper = (PROJECT_ROOT / "bin" / "cozy-storage").read_text(encoding="utf-8")
        self.assertIn("phone_additions = phones if first_scan", helper)

    def test_media_falls_back_when_a_preferred_player_disappears(self) -> None:
        controller = self.source("MediaController.qml")
        popover = self.source("MediaPopover.qml")
        self.assertIn("function reconcilePreferredPlayer()", controller)
        self.assertIn('root.preferredPlayerId = ""', controller)
        self.assertIn("function handlePlayerChange()", popover)
        self.assertIn("Switched to", popover)
        self.assertIn("id: emptyCloseTimer", popover)
        self.assertNotIn("if (!root.controller.available)\n                root.visible = false", popover)

    def test_media_metadata_change_clears_stale_artwork_and_progress(self) -> None:
        popover = self.source("MediaPopover.qml")
        self.assertIn("function trackKey()", popover)
        self.assertIn("function refreshTrackState(forceReset)", popover)
        self.assertIn('root.artworkUrl = ""', popover)
        self.assertIn("root.trackDuration = 0", popover)
        self.assertIn("root.displayedPosition = 0", popover)
        self.assertIn("source: root.artworkUrl", popover)


if __name__ == "__main__":
    unittest.main()
