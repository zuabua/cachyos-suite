import QtQuick
import "../theme"

Rectangle {
    id: root

    required property string imagePath
    required property bool selected
    signal activated()

    function fileUrl(path) {
        return "file://" + path.split("/").map(encodeURIComponent).join("/");
    }

    function fileName(path) {
        const parts = path.split("/");
        return parts.length > 0 ? parts[parts.length - 1] : path;
    }

    radius: Theme.styledRadius(15, Theme.radiusMedium)
    color: Theme.surface
    border.width: selected ? 2 : hover.hovered ? 1 : 0
    border.color: selected ? Theme.accent : Theme.border
    clip: true

    Image {
        anchors.fill: parent
        source: root.fileUrl(root.imagePath)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        sourceSize.width: 360
        sourceSize.height: 220
    }

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 34
        color: "#c0171416"

        Text {
            anchors.left: parent.left
            anchors.leftMargin: Theme.spaceMd
            anchors.right: selectedMark.left
            anchors.rightMargin: Theme.spaceSm
            anchors.verticalCenter: parent.verticalCenter
            text: root.fileName(root.imagePath)
            elide: Text.ElideMiddle
            color: Theme.text
            font.family: Theme.fontFamily
            font.weight: Theme.bodyWeight
            font.pixelSize: Theme.fontSize(10)
        }

        Text {
            id: selectedMark
            anchors.right: parent.right
            anchors.rightMargin: Theme.spaceMd
            anchors.verticalCenter: parent.verticalCenter
            visible: root.selected
            text: "●"
            color: Theme.accent
            font.pixelSize: Theme.fontSize(10)
        }
    }

    HoverHandler { id: hover }
    TapHandler { onTapped: root.activated() }
}
