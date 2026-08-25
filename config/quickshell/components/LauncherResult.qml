import QtQuick
import "../theme"

Rectangle {
    id: root

    required property string symbol
    required property string title
    required property string detail
    required property bool selected

    width: 548
    height: 54
    radius: 15
    color: selected || hover.hovered ? Theme.surfaceHover : "transparent"
    border.width: selected ? 1 : 0
    border.color: Theme.accentBorder

    Rectangle {
        id: iconSurface
        anchors.left: parent.left
        anchors.leftMargin: Theme.spaceSm
        anchors.verticalCenter: parent.verticalCenter
        width: 38
        height: 38
        radius: 13
        color: root.selected ? Theme.accentSoft : Theme.surface

        Text {
            anchors.centerIn: parent
            text: root.symbol
            color: root.selected ? Theme.accent : Theme.textMuted
            font.family: Theme.monoFamily
            font.pixelSize: 13
            font.weight: Font.DemiBold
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
            text: root.title
            color: Theme.text
            font.family: Theme.fontFamily
            font.pixelSize: 13
            font.weight: Font.DemiBold
        }

        Text {
            text: root.detail
            color: Theme.textMuted
            font.family: Theme.fontFamily
            font.pixelSize: 10
        }
    }

    Text {
        id: keyHint
        anchors.right: parent.right
        anchors.rightMargin: Theme.spaceMd
        anchors.verticalCenter: parent.verticalCenter
        text: root.selected ? "↵" : ""
        color: Theme.textMuted
        font.family: Theme.monoFamily
        font.pixelSize: 12
    }

    HoverHandler { id: hover }
}
