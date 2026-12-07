import QtQuick
import "../theme"

// A key and, optionally, what it does: "↵ open".
Row {
    id: cap

    property string key: ""
    property string label: ""
    property bool bright: false

    spacing: 5

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: Math.max(20, keyText.implicitWidth + 10)
        height: 20
        radius: 6
        color: cap.bright ? Theme.accentSoft : Theme.surface
        border.width: 1
        border.color: cap.bright ? Theme.accentBorder : Theme.border

        Text {
            id: keyText
            anchors.centerIn: parent
            text: cap.key
            color: cap.bright ? Theme.accent : Theme.textMuted
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize(10)
            font.weight: Theme.mediumWeight
        }
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        visible: cap.label.length > 0
        text: cap.label
        color: Theme.textMuted
        font.family: Theme.fontFamily
        font.weight: Theme.bodyWeight
        font.pixelSize: Theme.fontSize(10)
    }
}
