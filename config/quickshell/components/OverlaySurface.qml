import QtQuick
import QtQuick.Effects
import "../theme"

GlassSurface {
    id: root

    required property bool shown
    property bool animated: true

    radius: Theme.radiusLarge
    color: Theme.surfaceFrostedStrong
    scale: animated ? (shown ? 1 : 0.975) : 1
    opacity: animated ? (shown ? 1 : 0) : 1
    transformOrigin: Item.Top

    Behavior on scale {
        enabled: root.animated
        NumberAnimation { duration: Theme.animationNormal; easing.type: Easing.OutQuint }
    }
    Behavior on opacity {
        enabled: root.animated
        NumberAnimation { duration: Theme.animationFast; easing.type: Easing.OutCubic }
    }

    // Prevent the full-screen backdrop handler from closing the drawer when
    // the pointer event lands anywhere on its surface.
    TapHandler { }

    RectangularShadow {
        anchors.fill: parent
        z: -1
        radius: root.radius
        blur: 48
        spread: 2
        offset.y: 18
        color: "#59000000"
    }
}
