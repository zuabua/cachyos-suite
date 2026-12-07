import QtQuick
import "../theme"

Rectangle {
    id: root

    required property var entry
    required property bool selected
    signal activated()
    signal deleteRequested()

    width: 100
    height: 50
    radius: Theme.radiusMedium
    color: selected || hover.hovered ? Theme.accentSoft : "transparent"

    Rectangle {
        id: typeIcon
        anchors.left: parent.left
        anchors.leftMargin: Theme.spaceSm
        anchors.verticalCenter: parent.verticalCenter
        width: 34
        height: 34
        radius: Theme.radiusSmall
        color: root.entry.image ? Theme.accentSoft : Theme.surface

        Text {
            anchors.centerIn: parent
            text: Theme.icon(root.entry.image ? "image" : "text")
            color: root.entry.image ? Theme.accent : Theme.textMuted
            font.family: Theme.iconFamily
            font.pixelSize: Theme.fontSize(15)
            font.weight: Theme.strongWeight
        }
    }

    Column {
        anchors.left: typeIcon.right
        anchors.leftMargin: Theme.spaceMd
        anchors.right: deleteButton.left
        anchors.rightMargin: Theme.spaceSm
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Text {
            width: parent.width
            elide: Text.ElideRight
            text: root.entry.image ? "Image clipboard entry" : root.entry.preview
            color: Theme.text
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize(11)
            font.weight: Theme.strongWeight
        }

        Text {
            width: parent.width
            elide: Text.ElideRight
            text: root.entry.image
                ? (root.entry.imageDetail || root.entry.preview) : "Text"
            color: Theme.textMuted
            font.family: Theme.fontFamily
            font.weight: Theme.bodyWeight
            font.pixelSize: Theme.fontSize(9)
        }
    }

    Text {
        id: deleteButton
        anchors.right: parent.right
        anchors.rightMargin: Theme.spaceMd
        anchors.verticalCenter: parent.verticalCenter
        text: Theme.icon("close")
        color: deleteHover.hovered ? Theme.danger : Theme.textMuted
        font.pixelSize: Theme.fontSize(13)
        font.family: Theme.iconFamily

        HoverHandler { id: deleteHover }
        TapHandler {
            onTapped: function(eventPoint) {
                eventPoint.accepted = true;
                root.deleteRequested();
            }
        }
    }

    HoverHandler {
        id: hover
        onHoveredChanged: {
            if (hovered)
                root.forceActiveFocus();
        }
    }
    TapHandler {
        onTapped: function(eventPoint) {
            if (eventPoint.position.x < root.width - 40)
                root.activated();
        }
    }
}
