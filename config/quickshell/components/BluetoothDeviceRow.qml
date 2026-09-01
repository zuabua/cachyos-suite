import QtQuick
import Quickshell.Bluetooth
import "../theme"

Rectangle {
    id: root

    required property var device
    property string operationLabel: ""
    signal activated()
    signal operationProgressed()

    readonly property string displayName: device.name.length > 0
        ? device.name
        : device.deviceName.length > 0 ? device.deviceName : device.address
    readonly property bool busy: operationLabel.length > 0 || device.pairing
        || device.state === BluetoothDeviceState.Connecting
        || device.state === BluetoothDeviceState.Disconnecting

    width: 270
    height: 48
    radius: Theme.styledRadius(14, Theme.radiusMedium)
    color: hover.hovered ? Theme.surfaceHover : "transparent"
    border.width: device.connected && operationLabel.length === 0 ? 1 : 0
    border.color: Theme.accentBorder

    Rectangle {
        id: iconSurface
        anchors.left: parent.left
        anchors.leftMargin: Theme.spaceSm
        anchors.verticalCenter: parent.verticalCenter
        width: 32
        height: 32
        radius: Theme.styledRadius(11, Theme.radiusSmall)
        color: root.device.connected && root.operationLabel.length === 0
            ? Theme.accentSoft : Theme.surface

        Text {
            anchors.centerIn: parent
            text: "Bt"
            color: root.device.connected && root.operationLabel.length === 0
                ? Theme.accent : Theme.sage
            font.family: Theme.monoFamily
            font.pixelSize: Theme.fontSize(10)
            font.weight: Theme.strongWeight
        }
    }

    Column {
        anchors.left: iconSurface.right
        anchors.leftMargin: Theme.spaceSm
        anchors.right: actionLabel.left
        anchors.rightMargin: Theme.spaceSm
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Text {
            width: parent.width
            elide: Text.ElideRight
            text: root.displayName
            color: Theme.text
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize(12)
            font.weight: Theme.strongWeight
        }

        Text {
            width: parent.width
            elide: Text.ElideRight
            text: {
                if (root.operationLabel.length > 0)
                    return root.operationLabel;
                if (root.device.pairing)
                    return "Pairing…";
                if (root.device.state === BluetoothDeviceState.Connecting)
                    return "Connecting…";
                if (root.device.state === BluetoothDeviceState.Disconnecting)
                    return "Disconnecting…";
                let status = root.device.connected ? "Connected" : root.device.paired ? "Paired" : "Available";
                if (root.device.batteryAvailable)
                    status += " · " + Math.round(root.device.battery * 100) + "%";
                return status;
            }
            color: root.device.connected && root.operationLabel.length === 0
                ? Theme.accent : Theme.textMuted
            font.family: Theme.fontFamily
            font.weight: Theme.bodyWeight
            font.pixelSize: Theme.fontSize(10)
        }
    }

    Text {
        id: actionLabel
        anchors.right: parent.right
        anchors.rightMargin: Theme.spaceMd
        anchors.verticalCenter: parent.verticalCenter
        text: root.busy ? "…" : root.device.connected ? "×" : root.device.paired ? "›" : "+"
        color: root.device.connected && root.operationLabel.length === 0
            ? Theme.danger : Theme.textMuted
        font.family: Theme.monoFamily
        font.weight: Theme.bodyWeight
        font.pixelSize: Theme.fontSize(14)
    }

    Connections {
        target: root.device
        function onConnectedChanged() { root.operationProgressed(); }
        function onPairedChanged() { root.operationProgressed(); }
        function onPairingChanged() { root.operationProgressed(); }
    }

    HoverHandler { id: hover }
    TapHandler {
        enabled: !root.busy
        onTapped: root.activated()
    }
}
