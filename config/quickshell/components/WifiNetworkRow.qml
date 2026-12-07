import QtQuick
import Quickshell.Networking
import "../theme"

Rectangle {
    id: root

    required property var network
    signal activated()
    signal connectionFailed(var failedNetwork, int reason)
    signal savedStateChanged()

    readonly property int strength: Math.round(network.signalStrength * 100)
    readonly property bool secured: network.security !== WifiSecurityType.Open
        && network.security !== WifiSecurityType.Owe

    width: parent ? parent.width : 328
    height: 48
    radius: Theme.radiusMedium
    color: hover.hovered ? Theme.surfaceHover : "transparent"
    border.width: network.connected ? 1 : 0
    border.color: Theme.accentBorder

    Text {
        id: signalIcon
        anchors.left: parent.left
        anchors.leftMargin: Theme.spaceMd
        anchors.verticalCenter: parent.verticalCenter
        width: 26
        text: Theme.icon("wifi")
        opacity: 0.35 + root.strength / 100 * 0.65
        color: root.network.connected ? Theme.accent : Theme.text
        font.family: Theme.iconFamily
        font.pixelSize: Theme.fontSize(16)
    }

    Column {
        anchors.left: signalIcon.right
        anchors.leftMargin: Theme.spaceSm
        anchors.right: actionLabel.left
        anchors.rightMargin: Theme.spaceSm
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Text {
            width: parent.width
            elide: Text.ElideRight
            text: root.network.name
            color: Theme.text
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize(12)
            font.weight: Theme.strongWeight
        }

        Text {
            width: parent.width
            elide: Text.ElideRight
            text: {
                if (root.network.state === ConnectionState.Connecting)
                    return "Connecting…";
                if (root.network.state === ConnectionState.Disconnecting)
                    return "Disconnecting…";
                if (root.network.connected)
                    return "Connected";
                if (root.network.known)
                    return "Saved · " + root.strength + "%";
                return (root.secured ? "Secured · " : "Open · ") + root.strength + "%";
            }
            color: root.network.connected ? Theme.accent : Theme.textMuted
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
        text: Theme.icon(root.network.connected ? "close" : root.secured ? "lock" : "right")
        color: root.network.connected ? Theme.danger : Theme.textMuted
        font.family: Theme.iconFamily
        font.weight: Theme.bodyWeight
        font.pixelSize: Theme.fontSize(14)
    }

    Connections {
        target: root.network
        function onConnectionFailed(reason) {
            root.connectionFailed(root.network, reason);
        }
        function onKnownChanged() { root.savedStateChanged(); }
    }

    HoverHandler { id: hover }
    TapHandler {
        enabled: !root.network.stateChanging
        onTapped: root.activated()
    }
}
