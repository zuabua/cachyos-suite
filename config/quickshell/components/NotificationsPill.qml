import QtQuick
import "../theme"

StatusPill {
    id: root

    property int unreadCount: 0
    property bool quiet: false
    signal toggled()
    readonly property string statusDescription: quiet
        ? (unreadCount > 0 ? unreadCount + " unread · Quiet mode on" : "Quiet mode on")
        : unreadCount > 0 ? unreadCount + " unread notifications" : "No unread notifications"

    onQuietChanged: notificationCanvas.requestPaint()

    Connections {
        target: Theme
        function onMonochromeBarChanged() { notificationCanvas.requestPaint(); }
        function onTextMutedChanged() { notificationCanvas.requestPaint(); }
        function onAccentChanged() { notificationCanvas.requestPaint(); }
    }
    onBarTextColorChanged: notificationCanvas.requestPaint()

    implicitWidth: 28
    implicitHeight: 28
    accessibleName: "Notifications · " + statusDescription
    tooltip: root.statusDescription
    onActivated: root.toggled()

    Canvas {
        id: notificationCanvas
        anchors.centerIn: parent
        width: 14
        height: 14

        onPaint: {
            const context = getContext("2d");
            context.reset();
            context.strokeStyle = root.barStatusColor(root.quiet ? Theme.accent : Theme.textMuted);
            context.fillStyle = root.barStatusColor(root.quiet ? Theme.accent : Theme.textMuted);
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
        color: root.barStatusColor(Theme.accent)
        border.width: 1
        border.color: Theme.surfaceRaised
        visible: root.unreadCount > 0
    }

    Rectangle {
        anchors.centerIn: parent
        width: 17
        height: 1
        rotation: -42
        visible: root.quiet
        color: root.barStatusColor(Theme.accent)
    }

}
