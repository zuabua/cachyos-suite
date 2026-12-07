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
    property int position: 0
    property var shape: []
    readonly property bool symbolic: icon.endsWith("-symbolic") && shape.length === 0
    signal activated()
    signal highlighted()

    width: parent ? parent.width : 548
    height: 52
    radius: Theme.radiusMedium
    color: selected ? Theme.accentSoft : hover.hovered ? Theme.surface : "transparent"

    Accessible.role: Accessible.ListItem
    Accessible.name: root.title
    Accessible.description: root.detail
    Accessible.selected: root.selected
    Accessible.onPressAction: root.activated()

    Rectangle {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        visible: root.selected
        width: 3
        height: 24
        radius: 2
        color: Theme.accent
    }

    Rectangle {
        id: iconSurface
        anchors.left: parent.left
        anchors.leftMargin: Theme.spaceSm
        anchors.verticalCenter: parent.verticalCenter
        width: 38
        height: 38
        radius: Theme.radiusSmall
        color: "transparent"

        // A scene is recognised by the shape of its windows.
        Rectangle {
            anchors.centerIn: parent
            visible: root.shape.length > 0
            width: 38
            height: 25
            radius: 5
            color: Theme.surface
            border.width: 1
            border.color: root.selected ? Theme.accentBorder : Theme.border

            Repeater {
                model: root.shape

                Rectangle {
                    required property var modelData
                    x: 3 + modelData[0] * 32
                    y: 3 + modelData[1] * 19
                    width: Math.max(3, modelData[2] * 32 - 1)
                    height: Math.max(3, modelData[3] * 19 - 1)
                    radius: 2
                    color: root.selected ? Theme.accent : Theme.textMuted
                    border.width: 1
                    border.color: Theme.withAlpha(String(Theme.background), "80")
                }
            }
        }

        // Symbolic icons are drawn for light toolbars; use a tinted glyph instead.
        Icon {
            anchors.centerIn: parent
            visible: root.symbolic
            name: root.icon.startsWith("text-x") ? "file" : root.icon.startsWith("preferences") ? "cog"
                : root.icon.startsWith("view-grid") ? "apps" : root.icon.startsWith("user-trash") ? "close"
                : root.icon.startsWith("accessories-calc") ? "equal"
                : root.icon.startsWith("alarm") ? "bell"
                : root.icon.startsWith("system-lock") ? "lock" : "right"
            size: 21
            color: root.selected ? Theme.accent : Theme.textMuted
        }

        IconImage {
            id: appIcon
            anchors.centerIn: parent
            width: 28
            height: 28
            source: root.icon.length > 0 ? Quickshell.iconPath(root.icon, true) : ""
            visible: status === Image.Ready && !root.symbolic && root.shape.length === 0
        }

        Text {
            anchors.centerIn: parent
            visible: !appIcon.visible && !root.symbolic && root.shape.length === 0
            text: root.title.length > 0 ? root.title.charAt(0).toUpperCase() : "·"
            color: root.selected ? Theme.accent : Theme.textMuted
            font.family: Theme.fontFamily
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

    Row {
        id: keyHint
        anchors.right: parent.right
        anchors.rightMargin: Theme.spaceMd
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.spaceMd

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.hint.length > 0 && root.hint !== "recent" && root.hint !== "frequent"
            text: root.hint
            color: Theme.textMuted
            font.family: Theme.fontFamily
            font.weight: Theme.bodyWeight
            font.pixelSize: Theme.fontSize(10)
        }

        KeyCap {
            visible: root.position > 0
            key: root.selected ? "↵" : "⌃" + root.position
            bright: root.selected
        }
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
