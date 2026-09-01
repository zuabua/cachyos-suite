pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Notifications
import "../theme"

PopupWindow {
    id: root

    required property Item anchorItem
    required property var notificationService
    property bool toastEnabled: true
    property var currentNotification: null

    function visibleActionCount(notification) {
        if (notification === null)
            return 0;
        return (notification.actions || []).filter(function(action) {
            return String(action.text || "").trim().length > 0
                || String(action.identifier || "").trim().length > 0;
        }).length;
    }

    function showNotification(notification) {
        if (!root.toastEnabled)
            return;
        if (root.notificationService.quiet
                && notification.urgency !== NotificationUrgency.Critical)
            return;
        if (Hyprland.focusedWorkspace !== null
                && Hyprland.focusedWorkspace.hasFullscreen
                && notification.urgency !== NotificationUrgency.Critical)
            return;
        root.currentNotification = notification;
        root.visible = true;
        hideTimer.interval = notification.urgency === NotificationUrgency.Critical
            ? 8000
            : notification.expireTimeout > 0 ? Math.max(2500, Math.min(10000, notification.expireTimeout))
            : 5000;
        hideTimer.restart();
    }

    function hideToast() {
        hideTimer.stop();
        root.visible = false;
        root.currentNotification = null;
    }

    anchor.item: anchorItem
    anchor.edges: Edges.Bottom | Edges.Right
    anchor.gravity: Edges.Bottom | Edges.Left
    anchor.margins.top: Theme.spaceXl + 6
    implicitWidth: 304
    implicitHeight: root.visibleActionCount(currentNotification) > 0
        ? 120
        : currentNotification !== null && currentNotification.body.length > 55 ? 104 : 88
    color: "transparent"
    visible: false

    Connections {
        target: root.notificationService
        function onNotification(notification) {
            root.showNotification(notification);
        }
    }

    Loader {
        anchors.fill: parent
        active: root.currentNotification !== null
        sourceComponent: Component {
            NotificationCard {
                notification: root.currentNotification
                toast: true
                opacity: root.visible ? 1 : 0
                scale: root.visible ? 1 : 0.96
                transformOrigin: Item.TopRight

                Behavior on opacity {
                    NumberAnimation { duration: Theme.animationFast; easing.type: Easing.OutCubic }
                }
                Behavior on scale {
                    NumberAnimation { duration: Theme.animationNormal; easing.type: Easing.OutBack }
                }

                onActionInvoked: root.hideToast()
                TapHandler { onTapped: root.hideToast() }
            }
        }
    }

    Connections {
        target: root.currentNotification
        ignoreUnknownSignals: true
        function onClosed(reason) {
            root.hideToast();
        }
    }

    Timer {
        id: hideTimer
        onTriggered: root.hideToast()
    }
}
