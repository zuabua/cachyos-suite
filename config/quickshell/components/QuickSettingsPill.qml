import QtQuick
import "../theme"

Rectangle {
    id: root

    signal toggled()

    implicitWidth: 28
    implicitHeight: 28
    radius: 14
    color: hover.hovered ? Theme.surfaceHover : "transparent"

    Grid {
        anchors.centerIn: parent
        columns: 2
        spacing: 3

        Repeater {
            model: 4

            Rectangle {
                required property int index
                width: 4
                height: 4
                radius: 2
                color: index === 0 ? Theme.accent : Theme.textMuted
            }
        }
    }

    HoverHandler { id: hover }
    TapHandler { onTapped: root.toggled() }
}
