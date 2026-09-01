import QtQuick
import "../theme"

Rectangle {
    id: root

    required property var styleData
    property bool selected: false
    property bool available: true
    readonly property var tokens: styleData.tokens || ({})
    signal activated()

    width: 270
    height: 64
    radius: Theme.radiusMedium
    color: selected ? Theme.accentSoft : hover.hovered ? Theme.surfaceHover : Theme.surface
    border.width: Theme.borderWidth
    border.color: selected ? Theme.accentBorder : Theme.border
    opacity: available ? 1 : 0.5

    Column {
        anchors.left: parent.left
        anchors.leftMargin: Theme.spaceMd
        anchors.right: preview.left
        anchors.rightMargin: Theme.spaceMd
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Text {
            width: parent.width
            text: root.styleData.name || "Interface style"
            color: Theme.text
            font.family: String(root.tokens.fontFamily || Theme.fontFamily)
            font.pixelSize: Theme.fontSize(12)
            font.weight: Theme.strongWeight
            elide: Text.ElideRight
        }

        Text {
            width: parent.width
            text: root.styleData.description || ""
            color: Theme.textMuted
            font.family: String(root.tokens.fontFamily || Theme.fontFamily)
            font.weight: Theme.bodyWeight
            font.pixelSize: Theme.fontSize(9)
            elide: Text.ElideRight
        }
    }

    Item {
        id: preview
        anchors.right: parent.right
        anchors.rightMargin: Theme.spaceMd
        anchors.verticalCenter: parent.verticalCenter
        width: 78
        height: 42

        Rectangle {
            anchors.fill: parent
            radius: Number(root.tokens.radiusMedium || 12)
            color: Theme.withAlpha(Theme.palette.surfaceRaised || "#3a3235",
                String(root.tokens.frostedStrongAlpha || "d0"))
            border.width: Number(root.tokens.borderWidth === undefined ? 1 : root.tokens.borderWidth)
            border.color: Theme.withAlpha(Theme.palette.border || "#5f5150",
                String(root.tokens.borderAlpha || "66"))
        }

        Row {
            anchors.centerIn: parent
            spacing: Number(root.tokens.spaceSm || 7)

            Text {
                id: fontSample
                text: "Aa"
                color: Theme.text
                font.family: String(root.tokens.fontFamily || Theme.fontFamily)
                font.pixelSize: Math.round(14 * Number(root.tokens.fontScale || 100) / 100)
                font.weight: Number(root.tokens.headingWeight || 600)
            }

            Text {
                anchors.baseline: fontSample.baseline
                text: "01"
                color: Theme.accent
                font.family: String(root.tokens.monoFamily || Theme.monoFamily)
                font.pixelSize: Math.round(10 * Number(root.tokens.fontScale || 100) / 100)
                font.weight: Number(root.tokens.mediumWeight || 500)
            }
        }
    }

    HoverHandler { id: hover }
    TapHandler {
        enabled: root.available
        onTapped: root.activated()
    }
}
