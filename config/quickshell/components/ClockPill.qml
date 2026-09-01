import QtQuick
import "../theme"

StatusPill {
    id: root

    required property date date
    signal toggled()

    implicitWidth: clockText.implicitWidth + Theme.spaceLg * 2
    implicitHeight: 28
    accessibleName: Qt.formatDateTime(root.date, "dddd HH:mm")
    onActivated: root.toggled()

    Text {
        id: clockText
        anchors.centerIn: parent
        text: Qt.formatDateTime(root.date, "ddd  HH:mm")
        color: Theme.monochromeBar ? root.barTextColor : Theme.text
        font.family: Theme.fontFamily
        font.pixelSize: Theme.barFontSize(13)
        font.weight: Theme.strongWeight
    }

}
