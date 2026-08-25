import QtQuick
import "../theme"

Rectangle {
    id: root

    signal toggled()

    implicitWidth: 26
    implicitHeight: 26
    radius: 13
    color: hover.hovered ? Theme.surfaceHover : "transparent"

    Item {
        anchors.centerIn: parent
        width: 13
        height: 13

        Repeater {
            model: [
                { "x": 5, "y": 0, "warm": true },
                { "x": 9, "y": 5, "warm": false },
                { "x": 5, "y": 9, "warm": false },
                { "x": 0, "y": 5, "warm": false }
            ]

            Rectangle {
                required property var modelData
                x: modelData.x
                y: modelData.y
                width: 4
                height: 4
                radius: 2
                color: modelData.warm ? Theme.accent : Theme.sage
            }
        }
    }

    HoverHandler { id: hover }
    TapHandler { onTapped: root.toggled() }
}
