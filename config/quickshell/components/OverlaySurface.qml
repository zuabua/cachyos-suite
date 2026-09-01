import QtQuick
import "../theme"

GlassSurface {
    id: root

    required property bool shown
    property bool animated: true

    radius: Theme.styledRadius(28, Theme.radiusLarge)
    color: Theme.surfaceFrostedStrong
    scale: animated ? (shown ? 1 : 0.96) : 1
    opacity: animated ? (shown ? 1 : 0) : 1
    transformOrigin: Item.Top

    Behavior on scale {
        enabled: root.animated
        NumberAnimation { duration: Theme.animationNormal; easing.type: Easing.OutBack }
    }
    Behavior on opacity {
        enabled: root.animated
        NumberAnimation { duration: Theme.animationFast; easing.type: Easing.OutCubic }
    }

    // Prevent the full-screen backdrop handler from closing the drawer when
    // the pointer event lands anywhere on its surface.
    TapHandler { }
}
