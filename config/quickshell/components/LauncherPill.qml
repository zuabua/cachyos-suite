pragma ComponentBehavior: Bound

import QtQuick
import "../theme"

StatusPill {
    id: root

    signal toggled()

    implicitWidth: 26
    implicitHeight: 26
    accessibleName: "Application launcher"
    onActivated: root.toggled()

    Icon {
        anchors.centerIn: parent
        name: "search"
        size: 15
        color: root.barTextColor
    }
}
