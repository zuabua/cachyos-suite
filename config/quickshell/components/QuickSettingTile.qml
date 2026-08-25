import QtQuick
import "../theme"

Rectangle {
    id: root

    required property string symbol
    required property string title
    required property string detail
    property bool active: false

    signal toggled()

    width: 131
    height: 66
    radius: Theme.radiusMedium
    color: active ? Theme.accentSoft : Theme.surface
    border.width: 1
    border.color: active ? Theme.accentBorder : Theme.border

    Rectangle {
        id: iconSurface
        anchors.left: parent.left
        anchors.leftMargin: Theme.spaceMd
        anchors.verticalCenter: parent.verticalCenter
        width: 34
        height: 34
        radius: 12
        color: root.active ? Theme.accent : Theme.surfaceHover

        Text {
            anchors.centerIn: parent
            text: root.symbol
            color: root.active ? Theme.background : Theme.textMuted
            font.family: Theme.monoFamily
            font.pixelSize: 13
            font.weight: Font.DemiBold
        }
    }

    Column {
        anchors.left: iconSurface.right
        anchors.leftMargin: Theme.spaceSm
        anchors.right: parent.right
        anchors.rightMargin: Theme.spaceSm
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Text {
            width: parent.width
            elide: Text.ElideRight
            text: root.title
            color: Theme.text
            font.family: Theme.fontFamily
            font.pixelSize: 12
            font.weight: Font.DemiBold
        }

        Text {
            width: parent.width
            elide: Text.ElideRight
            text: root.detail
            color: root.active ? Theme.accent : Theme.textMuted
            font.family: Theme.fontFamily
            font.pixelSize: 10
        }
    }

    HoverHandler { id: hover }
    TapHandler { onTapped: root.toggled() }
}
