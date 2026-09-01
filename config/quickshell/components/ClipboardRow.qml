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
    radius: Theme.styledRadius(13, Theme.radiusMedium)
    color: selected || hover.hovered ? Theme.surfaceHover : "transparent"
    border.width: selected ? 1 : 0
    border.color: Theme.accentBorder

    Rectangle {
        id: typeIcon
        anchors.left: parent.left
        anchors.leftMargin: Theme.spaceSm
        anchors.verticalCenter: parent.verticalCenter
        width: 34
        height: 34
        radius: Theme.styledRadius(11, Theme.radiusSmall)
        color: root.entry.image ? Theme.accentSoft : Theme.surface

        Text {
            anchors.centerIn: parent
            text: root.entry.image ? "▧" : "T"
            color: root.entry.image ? Theme.accent : Theme.sage
            font.family: Theme.monoFamily
            font.pixelSize: Theme.fontSize(11)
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
        text: "×"
        color: deleteHover.hovered ? Theme.danger : Theme.textMuted
        font.family: Theme.monoFamily
        font.weight: Theme.bodyWeight
        font.pixelSize: Theme.fontSize(13)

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
