import QtQuick
import "../theme"

Rectangle {
    id: root

    property string title: ""
    property string description: ""
    default property alias contents: contentColumn.data

    implicitWidth: 620
    implicitHeight: contentColumn.implicitHeight + Theme.spaceLg * 2
    radius: Theme.radiusMedium
    color: Theme.surface
    border.width: Theme.borderWidth
    border.color: "transparent"

    Column {
        id: contentColumn
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: Theme.spaceLg
        spacing: Theme.spaceMd

        Column {
            width: parent.width
            spacing: 3
            visible: root.title.length > 0 || root.description.length > 0

            Text {
                width: parent.width
                visible: root.title.length > 0
                text: root.title
                color: Theme.text
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize(13)
                font.weight: Theme.strongWeight
                wrapMode: Text.Wrap
            }

            Text {
                width: parent.width
                visible: root.description.length > 0
                text: root.description
                color: Theme.textMuted
                font.family: Theme.fontFamily
                font.weight: Theme.bodyWeight
                font.pixelSize: Theme.fontSize(10)
                lineHeight: 1.25
                wrapMode: Text.Wrap
            }
        }
    }
}
