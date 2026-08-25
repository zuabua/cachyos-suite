import QtQuick
import Quickshell
import "../theme"

PopupWindow {
    id: root

    required property Item anchorItem

    function showPreview() {
        visible = true;
        hideTimer.restart();
    }

    anchor.item: anchorItem
    anchor.edges: Edges.Bottom | Edges.Right
    anchor.gravity: Edges.Bottom | Edges.Left
    anchor.margins.top: Theme.spaceXl + 6
    implicitWidth: 304
    implicitHeight: 88
    color: "transparent"
    visible: false

    NotificationCard {
        anchors.fill: parent
        appName: "Cozy shell"
        age: "now"
        title: "A softer interruption"
        body: "Notifications can be useful without demanding the room."
        symbol: "·"
        warm: true
        opacity: root.visible ? 1 : 0
        scale: root.visible ? 1 : 0.96
        transformOrigin: Item.TopRight

        Behavior on opacity {
            NumberAnimation { duration: Theme.animationFast; easing.type: Easing.OutCubic }
        }
        Behavior on scale {
            NumberAnimation { duration: Theme.animationNormal; easing.type: Easing.OutBack }
        }
    }

    Timer {
        id: hideTimer
        interval: 4200
        onTriggered: root.visible = false
    }
}
