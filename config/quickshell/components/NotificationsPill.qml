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

    implicitWidth: 28
    implicitHeight: 26
    accessibleName: "Notifications · " + statusDescription
    tooltip: root.statusDescription
    onActivated: root.toggled()

    Icon {
        anchors.centerIn: parent
        name: root.quiet ? "bellOff" : "bell"
        color: root.barTextColor
        opacity: root.quiet ? 0.5 : 1
    }

    Rectangle {
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.topMargin: 4
        anchors.rightMargin: 5
        width: 7
        height: 7
        radius: 4
        color: Theme.accent
        visible: root.unreadCount > 0
    }
}
