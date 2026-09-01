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

    width: 270
    height: 48
    radius: Theme.styledRadius(14, Theme.radiusMedium)
    color: hover.hovered ? Theme.surfaceHover : "transparent"
    border.width: network.connected ? 1 : 0
    border.color: Theme.accentBorder

    Text {
        id: signalIcon
        anchors.left: parent.left
        anchors.leftMargin: Theme.spaceMd
        anchors.verticalCenter: parent.verticalCenter
        width: 26
        text: root.strength >= 70 ? "▂▅█" : root.strength >= 40 ? "▂▅·" : "▂··"
        color: root.network.connected ? Theme.accent : Theme.sage
        font.family: Theme.monoFamily
        font.weight: Theme.bodyWeight
        font.pixelSize: Theme.fontSize(10)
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
        text: root.network.connected ? "×" : root.secured ? "⌁" : "›"
        color: root.network.connected ? Theme.danger : Theme.textMuted
        font.family: Theme.monoFamily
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
