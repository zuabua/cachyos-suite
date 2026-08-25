import QtQuick
import "../theme"

Rectangle {
    id: root

    property int unreadCount: 2
    signal toggled()

    implicitWidth: 28
    implicitHeight: 28
    radius: 14
    color: hover.hovered ? Theme.surfaceHover : "transparent"

    Canvas {
        anchors.centerIn: parent
        width: 14
        height: 14

        onPaint: {
            const context = getContext("2d");
            context.reset();
            context.strokeStyle = Theme.textMuted;
            context.fillStyle = Theme.textMuted;
            context.lineWidth = 1.5;
            context.lineCap = "round";
            context.beginPath();
            context.moveTo(3, 9.5);
            context.quadraticCurveTo(4.2, 8.2, 4.2, 5.8);
            context.quadraticCurveTo(4.2, 2.8, 7, 2.8);
            context.quadraticCurveTo(9.8, 2.8, 9.8, 5.8);
            context.quadraticCurveTo(9.8, 8.2, 11, 9.5);
            context.stroke();
            context.beginPath();
            context.moveTo(5.8, 11.2);
            context.quadraticCurveTo(7, 12.3, 8.2, 11.2);
            context.stroke();
        }
    }

    Rectangle {
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.topMargin: 4
        anchors.rightMargin: 3
        width: 6
        height: 6
        radius: 3
        color: Theme.accent
        border.width: 1
        border.color: Theme.surfaceRaised
        visible: root.unreadCount > 0
    }

    HoverHandler { id: hover }
    TapHandler { onTapped: root.toggled() }
}
