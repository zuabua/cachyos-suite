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

    implicitWidth: 28
    implicitHeight: 28
    accessibleName: root.statusDescription
    tooltip: root.statusDescription
    onActivated: root.toggled()

    Grid {
        anchors.centerIn: parent
        columns: 2
        spacing: 3

        Repeater {
            model: 4

            Rectangle {
                required property int index
                width: 4
                height: 4
                radius: 2
                color: {
                    if (Theme.monochromeBar)
                        return root.barTextColor;
                    if (index === 0)
                        return Theme.accent;
                    if (index === 1 && root.controller.wifiPresent) {
                        if (root.controller.wifiConnected)
                            return Theme.blue;
                        if (root.controller.wifiEnabled)
                            return Theme.warning;
                    }
                    if (index === 2 && root.controller.bluetoothAvailable
                            && root.controller.connectedBluetoothDevices > 0)
                        return Theme.purple;
                    return Theme.textMuted;
                }
                opacity: {
                    if (index === 1 && root.controller.wifiConnected)
                        return 0.45 + root.controller.wifiStrength / 100 * 0.55;
                    if (index === 2 && root.controller.bluetoothAvailable
                            && root.controller.bluetoothEnabled)
                        return root.controller.connectedBluetoothDevices > 0 ? 1 : 0.58;
                    if (index === 3 && root.controller.brightnessAvailable)
                        return 0.35 + root.controller.brightness * 0.65;
                    return index === 0 ? 1 : 0.48;
                }
            }
        }
    }

}
