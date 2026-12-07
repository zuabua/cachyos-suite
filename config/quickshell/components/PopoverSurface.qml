import QtQuick
import "../theme"

GlassSurface {
    id: root

    required property bool shown
    property bool strong: false

    color: strong ? Theme.surfaceFrostedStrong : Theme.surfaceFrosted
    radius: Theme.radiusLarge
    opacity: shown ? 1 : 0
    scale: shown ? 1 : 0.975
    transformOrigin: Item.TopRight

    Behavior on opacity {
        NumberAnimation { duration: Theme.animationFast; easing.type: Easing.OutCubic }
    }
    Behavior on scale {
        NumberAnimation { duration: Theme.animationNormal; easing.type: Easing.OutQuint }
    }
}
