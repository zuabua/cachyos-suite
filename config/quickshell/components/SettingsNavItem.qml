import QtQuick
import "../theme"

Rectangle {
    id: root

    required property string symbol
    required property string title
    property string subtitle: ""
    property bool selected: false
    property bool available: true
    signal activated()

    width: parent ? parent.width : 210
    height: 48
    radius: Theme.styledRadius(14, Theme.radiusMedium)
    color: selected ? Theme.accentSoft : hover.hovered ? Theme.surfaceHover : "transparent"
    border.width: activeFocus ? 2 : selected ? 1 : 0
    border.color: Theme.accentBorder
    opacity: available ? 1 : 0.42
    activeFocusOnTab: available

    Accessible.role: Accessible.PageTab
    Accessible.name: root.title
    Accessible.description: root.subtitle
    Accessible.selected: root.selected
    Accessible.onPressAction: if (root.available) root.activated()

    Rectangle {
        id: mark
        anchors.left: parent.left
        anchors.leftMargin: Theme.spaceSm
        anchors.verticalCenter: parent.verticalCenter
        width: 30
        height: 30
        radius: Theme.styledRadius(10, Theme.radiusSmall)
        color: root.selected ? Theme.accent : Theme.withAlpha(Theme.textMuted, "18")

        Text {
            anchors.centerIn: parent
            text: root.symbol
            color: root.selected ? Theme.background : Theme.textMuted
            font.family: Theme.monoFamily
            font.pixelSize: Theme.fontSize(11)
            font.weight: Theme.strongWeight
        }
    }

    Column {
        anchors.left: mark.right
        anchors.leftMargin: Theme.spaceSm
        anchors.right: parent.right
        anchors.rightMargin: Theme.spaceSm
        anchors.verticalCenter: parent.verticalCenter
        spacing: 1

        Text {
            width: parent.width
            text: root.title
            color: root.selected ? Theme.text : Theme.textMuted
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize(11)
            font.weight: Theme.strongWeight
            elide: Text.ElideRight
        }

        Text {
            width: parent.width
            visible: root.subtitle.length > 0
            text: root.subtitle
            color: Theme.textMuted
            opacity: 0.72
            font.family: Theme.fontFamily
            font.weight: Theme.bodyWeight
            font.pixelSize: Theme.fontSize(8)
            elide: Text.ElideRight
        }
    }

    HoverHandler { id: hover }
    TapHandler {
        enabled: root.available
        onTapped: root.activated()
    }
    Keys.onPressed: function(event) {
        if (root.available && (event.key === Qt.Key_Return || event.key === Qt.Key_Enter
                || event.key === Qt.Key_Space)) {
            root.activated();
            event.accepted = true;
        }
    }
}
