import QtQuick
import "../theme"

Rectangle {
    id: root

    required property date date
    signal toggled()

    implicitWidth: clockText.implicitWidth + Theme.spaceLg * 2
    implicitHeight: 28
    radius: 14
    color: hover.hovered ? Theme.surfaceHover : "transparent"

    Text {
        id: clockText
        anchors.centerIn: parent
        text: Qt.formatDateTime(root.date, "ddd  HH:mm")
        color: Theme.text
        font.family: Theme.fontFamily
        font.pixelSize: 13
        font.weight: Font.DemiBold
    }

    HoverHandler { id: hover }
    TapHandler { onTapped: root.toggled() }
}
