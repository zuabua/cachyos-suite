import QtQuick
import "../theme"

Rectangle {
    id: root

    required property var volume
    property bool busy: false
    signal openRequested()
    signal unlockRequested()
    signal ejectRequested()

    implicitHeight: 82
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
            text: root.volume.kind === "sd" ? "SD" : "USB"
            color: Theme.accent
            font.family: Theme.monoFamily
            font.pixelSize: Theme.fontSize(9)
            font.weight: Theme.strongWeight
        }
    }

    Column {
        anchors.left: deviceIcon.right
        anchors.leftMargin: Theme.spaceSm
        anchors.right: actions.left
        anchors.rightMargin: Theme.spaceSm
        anchors.verticalCenter: parent.verticalCenter
        spacing: 3

        Text {
            width: parent.width
            text: String(root.volume.name || "Removable drive")
            color: Theme.text
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize(11)
            font.weight: Theme.strongWeight
            elide: Text.ElideRight
        }

        Text {
            width: parent.width
            text: root.volume.encrypted
                ? "Encrypted · " + (root.volume.unlocked
                    ? (root.volume.mounted ? "unlocked and mounted" : "unlocked")
                    : "locked")
                : String(root.volume.sizeLabel || "") + " · "
                    + (root.volume.mounted ? "mounted" : "ready to mount")
            color: root.volume.encrypted && !root.volume.unlocked
                ? Theme.warning : Theme.textMuted
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize(9)
            font.weight: Theme.bodyWeight
            elide: Text.ElideRight
        }
    }

    Row {
        id: actions
        anchors.right: parent.right
        anchors.rightMargin: Theme.spaceSm
        anchors.verticalCenter: parent.verticalCenter
        spacing: 5

        ActionButton {
            label: root.busy ? "Working…"
                : root.volume.encrypted && !root.volume.unlocked ? "Unlock" : "Open"
            implicitWidth: 62
            implicitHeight: 32
            available: !root.busy
            onChosen: {
                if (root.volume.encrypted && !root.volume.unlocked)
                    root.unlockRequested();
                else
                    root.openRequested();
            }
        }

        ActionButton {
            label: "Eject"
            implicitWidth: 58
            implicitHeight: 32
            available: !root.busy
            onChosen: root.ejectRequested()
        }
    }
}
