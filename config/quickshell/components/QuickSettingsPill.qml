pragma ComponentBehavior: Bound

import QtQuick
import "../theme"

StatusPill {
    id: root

    required property var controller
    signal toggled()

    readonly property string statusDescription: {
        const parts = [];
        if (controller.wifiPresent)
            parts.push("Wi-Fi: " + controller.wifiDetail()
                + (controller.wifiConnected ? " (" + controller.wifiStrength + "%)" : ""));
        if (controller.bluetoothAvailable)
            parts.push("Bluetooth: " + controller.bluetoothDetail());
        if (controller.brightnessAvailable)
            parts.push("Brightness: " + Math.round(controller.brightness * 100) + "%");
        return parts.length > 0 ? parts.join(" · ") : "Quick Settings";
    }

    implicitWidth: statusRow.implicitWidth + Theme.spaceSm * 2
    implicitHeight: 26
    accessibleName: root.statusDescription
    tooltip: root.statusDescription
    onActivated: root.toggled()

    Row {
        id: statusRow
        anchors.centerIn: parent
        spacing: Theme.spaceSm

        Icon {
            visible: root.controller.wifiPresent
            name: root.controller.wifiConnected ? "wifi" : "wifiOff"
            color: root.barTextColor
            opacity: root.controller.wifiConnected
                ? 0.6 + root.controller.wifiStrength / 100 * 0.4 : 0.5
        }

        Icon {
            visible: root.controller.bluetoothAvailable && root.controller.bluetoothEnabled
            name: "bluetooth"
            color: root.controller.connectedBluetoothDevices > 0 ? Theme.accent : root.barTextColor
            opacity: root.controller.connectedBluetoothDevices > 0 ? 1 : 0.6
        }

        Icon {
            visible: !root.controller.wifiPresent
            name: "cog"
            color: root.barTextColor
        }
    }
}
