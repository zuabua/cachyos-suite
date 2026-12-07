import QtQuick
import "../theme"

Rectangle {
    id: root

    required property var themeData
    property bool selected: false
    property bool available: true
    signal activated()

    width: parent ? parent.width : 328
    height: 54
    radius: Theme.radiusMedium
    color: selected ? Theme.accentSoft : hover.hovered ? Theme.surfaceHover : Theme.surface
    border.width: Theme.borderWidth
    border.color: selected ? Theme.accentBorder : Theme.border
    opacity: available ? 1 : 0.5

    Column {
        anchors.left: parent.left
        anchors.leftMargin: Theme.spaceMd
        anchors.right: swatches.left
        anchors.rightMargin: Theme.spaceSm
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Text {
            width: parent.width
            text: root.themeData.name || "Theme"
            color: Theme.text
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize(12)
            font.weight: Theme.strongWeight
            elide: Text.ElideRight
        }

        Text {
            width: parent.width
            text: root.themeData.description || ""
            color: Theme.textMuted
            font.family: Theme.fontFamily
            font.weight: Theme.bodyWeight
            font.pixelSize: Theme.fontSize(9)
            elide: Text.ElideRight
        }
    }

    Row {
        id: swatches
        anchors.right: parent.right
        anchors.rightMargin: Theme.spaceMd
        anchors.verticalCenter: parent.verticalCenter
        spacing: -3

        Repeater {
            model: {
                const palette = root.themeData.palette || {};
                return [
                    palette.background,
                    palette.surface,
                    palette.accent,
                    palette.sage,
                    palette.text
                ];
            }

            Rectangle {
                required property var modelData
                width: 16
                height: 16
                radius: Theme.radiusSmall
                color: modelData || Theme.surface
                border.width: 1
                border.color: "#5520181b"
            }
        }
    }

    HoverHandler { id: hover }
    TapHandler {
        enabled: root.available
        onTapped: root.activated()
    }
}
