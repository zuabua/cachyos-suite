import QtQuick
import "../theme"

Rectangle {
    id: root

    required property var profile
    property bool confirming: false
    property bool busy: false
    signal forgetRequested()

    width: 270
    height: 44
    radius: Theme.styledRadius(13, Theme.radiusMedium)
    color: hover.hovered || confirming ? Theme.surfaceHover : "transparent"
    border.width: confirming ? 1 : 0
    border.color: confirming ? Theme.withAlpha(Theme.danger, "65") : "transparent"

    Rectangle {
        id: savedMark
        anchors.left: parent.left
        anchors.leftMargin: Theme.spaceMd
        anchors.verticalCenter: parent.verticalCenter
        width: 28
        height: 28
        radius: Theme.styledRadius(10, Theme.radiusSmall)
        color: root.profile.active ? Theme.accentSoft : Theme.surface

        Text {
            anchors.centerIn: parent
            text: root.profile.active ? "●" : "⌁"
            color: root.profile.active ? Theme.accent : Theme.sage
            font.family: Theme.monoFamily
            font.weight: Theme.bodyWeight
            font.pixelSize: Theme.fontSize(root.profile.active ? 7 : 10)
        }
    }

    Column {
        anchors.left: savedMark.right
        anchors.leftMargin: Theme.spaceSm
        anchors.right: actionLabel.left
        anchors.rightMargin: Theme.spaceSm
        anchors.verticalCenter: parent.verticalCenter
        spacing: 1

        Text {
            width: parent.width
            elide: Text.ElideRight
            text: String(root.profile.name || "Saved network")
            color: Theme.text
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize(11)
            font.weight: Theme.strongWeight
        }

        Text {
            width: parent.width
            elide: Text.ElideRight
            text: root.confirming && root.profile.active ? "Disconnect and forget this network"
                : root.confirming ? "Remove this saved profile"
                : root.profile.active ? "Connected · saved"
                : root.profile.autoconnect ? "Saved · joins automatically" : "Saved"
            color: root.confirming ? Theme.danger
                : root.profile.active ? Theme.accent : Theme.textMuted
            font.family: Theme.fontFamily
            font.weight: Theme.bodyWeight
            font.pixelSize: Theme.fontSize(9)
        }
    }

    Text {
        id: actionLabel
        anchors.right: parent.right
        anchors.rightMargin: Theme.spaceMd
        anchors.verticalCenter: parent.verticalCenter
        text: root.busy ? "forgetting…" : root.confirming ? "confirm" : "forget"
        color: root.confirming ? Theme.danger : Theme.textMuted
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize(9)
        font.weight: root.confirming ? Theme.strongWeight : Theme.bodyWeight
    }

    HoverHandler { id: hover }
    TapHandler {
        enabled: !root.busy
        onTapped: root.forgetRequested()
    }
}
