import QtQuick
import "../theme"

Rectangle {
    id: root

    required property var device
    property bool confirming: false
    property bool busy: false
    property bool connectionBusy: false
    signal connectionRequested()
    signal forgetRequested()

    readonly property string displayName: device.name.length > 0
        ? device.name : device.deviceName.length > 0 ? device.deviceName : device.address

    width: 270
    height: 44
    radius: Theme.styledRadius(13, Theme.radiusMedium)
    color: hover.hovered || confirming ? Theme.surfaceHover : "transparent"
    border.width: confirming ? 1 : 0
    border.color: confirming ? Theme.withAlpha(Theme.danger, "65") : "transparent"

    Rectangle {
        anchors.left: parent.left
        anchors.leftMargin: Theme.spaceMd
        anchors.verticalCenter: parent.verticalCenter
        width: 28
        height: 28
        radius: Theme.styledRadius(10, Theme.radiusSmall)
        color: root.device.connected ? Theme.accentSoft : Theme.surface

        Text {
            anchors.centerIn: parent
            text: "Bt"
            color: root.device.connected ? Theme.accent : Theme.sage
            font.family: Theme.monoFamily
            font.pixelSize: Theme.fontSize(8)
            font.weight: Theme.strongWeight
        }
    }

    Column {
        anchors.left: parent.left
        anchors.leftMargin: 52
        anchors.right: actions.left
        anchors.rightMargin: Theme.spaceSm
        anchors.verticalCenter: parent.verticalCenter
        spacing: 1

        Text {
            width: parent.width
            elide: Text.ElideRight
            text: root.displayName
            color: Theme.text
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize(11)
            font.weight: Theme.strongWeight
        }

        Text {
            width: parent.width
            elide: Text.ElideRight
            text: root.confirming && root.device.connected ? "Disconnect and remove this device"
                : root.confirming ? "Remove this paired device"
                : root.device.connected ? "Connected · paired" : "Paired"
            color: root.confirming ? Theme.danger
                : root.device.connected ? Theme.accent : Theme.textMuted
            font.family: Theme.fontFamily
            font.weight: Theme.bodyWeight
            font.pixelSize: Theme.fontSize(9)
        }
    }

    Row {
        id: actions
        anchors.right: parent.right
        anchors.rightMargin: Theme.spaceSm
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Rectangle {
            width: root.device.connected ? 62 : 50
            height: 26
            radius: Theme.styledRadius(8, Theme.radiusSmall)
            color: connectHover.hovered ? Theme.surfaceHover : "transparent"

            Text {
                anchors.centerIn: parent
                text: root.connectionBusy ? "…"
                    : root.device.connected ? "disconnect" : "connect"
                color: root.device.connected ? Theme.danger : Theme.accent
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize(9)
                font.weight: Theme.strongWeight
            }
            HoverHandler { id: connectHover }
            TapHandler {
                enabled: !root.connectionBusy && !root.busy
                onTapped: root.connectionRequested()
            }
        }

        Rectangle {
            width: root.confirming || root.busy ? 56 : 46
            height: 26
            radius: Theme.styledRadius(8, Theme.radiusSmall)
            color: removeHover.hovered || root.confirming ? Theme.surfaceHover : "transparent"

            Text {
                anchors.centerIn: parent
                text: root.busy ? "removing…" : root.confirming ? "confirm" : "remove"
                color: root.confirming ? Theme.danger : Theme.textMuted
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize(9)
                font.weight: root.confirming ? Theme.strongWeight : Theme.bodyWeight
            }
            HoverHandler { id: removeHover }
            TapHandler {
                enabled: !root.busy && !root.connectionBusy
                onTapped: root.forgetRequested()
            }
        }
    }

    HoverHandler { id: hover }
}
