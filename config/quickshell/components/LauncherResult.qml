import QtQuick
import Quickshell
import Quickshell.Widgets
import "../theme"

Rectangle {
    id: root

    required property string icon
    required property string title
    required property string detail
    required property bool selected
    property string hint: ""
    signal activated()
    signal highlighted()

    width: parent ? parent.width : 548
    height: 54
    radius: Theme.radiusMedium
    color: selected || hover.hovered ? Theme.surfaceHover : "transparent"
    border.width: selected ? 1 : 0
    border.color: Theme.accentBorder

    Accessible.role: Accessible.ListItem
    Accessible.name: root.title
    Accessible.description: root.detail
    Accessible.selected: root.selected
    Accessible.onPressAction: root.activated()

    Rectangle {
        id: iconSurface
        anchors.left: parent.left
        anchors.leftMargin: Theme.spaceSm
        anchors.verticalCenter: parent.verticalCenter
        width: 38
        height: 38
        radius: Theme.radiusSmall
        color: root.selected ? Theme.accentSoft : Theme.surface

        IconImage {
            id: appIcon
            anchors.centerIn: parent
            width: 24
            height: 24
            source: root.icon.length > 0 ? Quickshell.iconPath(root.icon, true) : ""
            visible: status === Image.Ready
        }

        Text {
            anchors.centerIn: parent
            visible: !appIcon.visible
            text: root.title.length > 0 ? root.title.charAt(0).toUpperCase() : "·"
            color: root.selected ? Theme.accent : Theme.textMuted
            font.family: Theme.monoFamily
            font.pixelSize: Theme.fontSize(13)
            font.weight: Theme.strongWeight
        }
    }

    Column {
        anchors.left: iconSurface.right
        anchors.leftMargin: Theme.spaceMd
        anchors.right: keyHint.left
        anchors.rightMargin: Theme.spaceMd
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Text {
            width: parent.width
            elide: Text.ElideRight
            text: root.title
            color: Theme.text
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize(13)
            font.weight: Theme.strongWeight
        }

        Text {
            width: parent.width
            elide: Text.ElideRight
            text: root.detail
            color: Theme.textMuted
            font.family: Theme.fontFamily
            font.weight: Theme.bodyWeight
            font.pixelSize: Theme.fontSize(10)
        }
    }

    Text {
        id: keyHint
        anchors.right: parent.right
        anchors.rightMargin: Theme.spaceMd
        anchors.verticalCenter: parent.verticalCenter
        text: root.selected ? "↵" : root.hint
        color: root.hint.length > 0 && !root.selected ? Theme.sage : Theme.textMuted
        font.family: Theme.monoFamily
        font.weight: Theme.bodyWeight
        font.pixelSize: Theme.fontSize(root.selected ? 12 : 9)
    }

    HoverHandler {
        id: hover
        onHoveredChanged: {
            if (hovered)
                root.highlighted();
        }
    }
    TapHandler { onTapped: root.activated() }
}
