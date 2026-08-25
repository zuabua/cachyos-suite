import QtQuick
import "../theme"

Rectangle {
    id: root

    required property string appName
    required property string age
    required property string title
    required property string body
    property string symbol: "·"
    property bool warm: false

    width: 304
    height: body.length > 55 ? 104 : 88
    radius: Theme.radiusMedium
    color: cardHover.hovered ? Theme.surfaceHover : Theme.surface
    border.width: 1
    border.color: Theme.border

    Rectangle {
        id: appIcon
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.margins: Theme.spaceMd
        width: 34
        height: 34
        radius: 12
        color: root.warm ? Theme.accentSoft : Theme.surfaceHover

        Text {
            anchors.centerIn: parent
            text: root.symbol
            color: root.warm ? Theme.accent : Theme.sage
            font.family: Theme.monoFamily
            font.pixelSize: 14
            font.weight: Font.DemiBold
        }
    }

    Column {
        anchors.left: appIcon.right
        anchors.leftMargin: Theme.spaceMd
        anchors.right: parent.right
        anchors.rightMargin: Theme.spaceMd
        anchors.top: parent.top
        anchors.topMargin: Theme.spaceMd
        spacing: 3

        Item {
            width: parent.width
            height: 15

            Text {
                anchors.left: parent.left
                text: root.appName
                color: Theme.textMuted
                font.family: Theme.fontFamily
                font.pixelSize: 10
                font.weight: Font.DemiBold
            }

            Text {
                anchors.right: parent.right
                text: root.age
                color: Theme.textMuted
                opacity: 0.72
                font.family: Theme.monoFamily
                font.pixelSize: 9
            }
        }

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
            maximumLineCount: 2
            elide: Text.ElideRight
            wrapMode: Text.Wrap
            text: root.body
            color: Theme.textMuted
            font.family: Theme.fontFamily
            font.pixelSize: 10
            lineHeight: 1.15
        }
    }

    HoverHandler { id: cardHover }
}
