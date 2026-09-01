import QtQuick
import "../theme"

Rectangle {
    id: root

    required property var phone
    property bool busy: false
    signal openRequested()

    implicitHeight: 76
    radius: Theme.styledRadius(13, Theme.radiusMedium)
    color: Theme.surface
    border.width: 1
    border.color: Theme.border

    Rectangle {
        id: deviceIcon
        anchors.left: parent.left
        anchors.leftMargin: Theme.spaceMd
        anchors.verticalCenter: parent.verticalCenter
        width: 36
        height: 36
        radius: Theme.styledRadius(11, Theme.radiusSmall)
        color: Theme.accentSoft

        Text {
            anchors.centerIn: parent
            text: "TEL"
            color: Theme.accent
            font.family: Theme.monoFamily
            font.pixelSize: Theme.fontSize(8)
            font.weight: Theme.strongWeight
        }
    }

    Column {
        anchors.left: deviceIcon.right
        anchors.leftMargin: Theme.spaceSm
        anchors.right: browseButton.left
        anchors.rightMargin: Theme.spaceSm
        anchors.verticalCenter: parent.verticalCenter
        spacing: 3

        Text {
            width: parent.width
            text: String(root.phone.name || "Android phone")
            color: Theme.text
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize(11)
            font.weight: Theme.strongWeight
            elide: Text.ElideRight
        }

        Text {
            width: parent.width
            text: root.phone.mounted ? "File access ready"
                : root.phone.canMount ? "Unlock and approve access if prompted"
                : "Choose File transfer on the phone"
            color: root.phone.canMount || root.phone.mounted
                ? Theme.textMuted : Theme.warning
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize(9)
            font.weight: Theme.bodyWeight
            elide: Text.ElideRight
        }
    }

    ActionButton {
        id: browseButton
        anchors.right: parent.right
        anchors.rightMargin: Theme.spaceSm
        anchors.verticalCenter: parent.verticalCenter
        label: root.busy ? "Opening…" : "Browse"
        implicitWidth: 70
        implicitHeight: 32
        available: !root.busy && (root.phone.mounted || root.phone.canMount)
        unavailableReason: "Unlock the phone, choose File transfer, and allow access."
        onChosen: root.openRequested()
    }
}
