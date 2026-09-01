import QtQuick
import "../theme"

Rectangle {
    id: root

    required property var node
    required property string title
    required property string detail
    property bool selected: false
    property bool busy: false

    signal activated()

    height: 43
    radius: Theme.styledRadius(11, Theme.radiusSmall)
    color: selected ? Theme.accentSoft : hover.hovered ? Theme.surfaceHover : "transparent"
    border.width: busy ? 1 : 0
    border.color: Theme.accentBorder

    Column {
        anchors.left: parent.left
        anchors.leftMargin: Theme.spaceSm
        anchors.right: stateText.left
        anchors.rightMargin: Theme.spaceSm
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Text {
            width: parent.width
            text: root.title
            elide: Text.ElideRight
            color: root.selected ? Theme.accent : Theme.text
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize(10)
            font.weight: Theme.strongWeight
        }

        Text {
            width: parent.width
            text: root.detail
            elide: Text.ElideRight
            color: Theme.textMuted
            font.family: Theme.fontFamily
            font.weight: Theme.bodyWeight
            font.pixelSize: Theme.fontSize(8)
        }
    }

    Text {
        id: stateText
        anchors.right: parent.right
        anchors.rightMargin: Theme.spaceSm
        anchors.verticalCenter: parent.verticalCenter
        text: root.busy ? "…" : root.selected ? "default" : ""
        color: root.selected ? Theme.accent : Theme.textMuted
        font.family: Theme.monoFamily
        font.weight: Theme.bodyWeight
        font.pixelSize: Theme.fontSize(8)
    }

    HoverHandler { id: hover }
    TapHandler { enabled: !root.busy; onTapped: root.activated() }
}
