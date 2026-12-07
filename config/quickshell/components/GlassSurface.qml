import QtQuick
import "../theme"

// Smoked glass with a lit top edge: the shell's one recurring motif.
Rectangle {
    id: glass

    property bool lit: true

    color: Theme.surfaceFrosted
    radius: Theme.radiusMedium
    border.width: Theme.borderWidth
    border.color: Theme.border

    Rectangle {
        visible: glass.lit
        z: 1
        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width - glass.radius * 2
        height: 1.5
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: "transparent" }
            GradientStop { position: 0.5; color: Theme.accent }
            GradientStop { position: 1; color: "transparent" }
        }
    }
}
