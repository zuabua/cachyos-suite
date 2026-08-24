import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Services.Pipewire
import "../theme"

PopupWindow {
    id: root

    required property Item anchorItem
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property bool available: sink !== null && sink.audio !== null

    anchor.item: anchorItem
    anchor.edges: Edges.Bottom | Edges.Right
    anchor.gravity: Edges.Bottom | Edges.Left
    anchor.margins.top: Theme.spaceSm
    width: 320
    height: 168
    color: "transparent"
    grabFocus: true

    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }

    GlassSurface {
        id: surface
        anchors.fill: parent
        color: Theme.surfaceRaised
        radius: Theme.radiusLarge
        opacity: root.visible ? 1 : 0
        scale: root.visible ? 1 : 0.96
        transformOrigin: Item.TopRight

        Behavior on opacity {
            NumberAnimation { duration: Theme.animationFast; easing.type: Easing.OutCubic }
        }
        Behavior on scale {
            NumberAnimation { duration: Theme.animationNormal; easing.type: Easing.OutBack }
        }

        Column {
            anchors.fill: parent
            anchors.margins: Theme.spaceXl
            spacing: Theme.spaceLg

            Row {
                width: parent.width
                spacing: Theme.spaceMd

                Rectangle {
                    width: 42
                    height: 42
                    radius: 14
                    color: Theme.surfaceHover

                    Text {
                        anchors.centerIn: parent
                        text: root.available && root.sink.audio.muted ? "×" : "♪"
                        color: root.available && root.sink.audio.muted ? Theme.danger : Theme.accent
                        font.pixelSize: 20
                    }

                    TapHandler {
                        enabled: root.available
                        onTapped: root.sink.audio.muted = !root.sink.audio.muted
                    }
                }

                Column {
                    width: parent.width - 54
                    spacing: 3

                    Text {
                        text: "Sound"
                        color: Theme.text
                        font.family: Theme.fontFamily
                        font.pixelSize: 16
                        font.weight: Font.DemiBold
                    }

                    Text {
                        width: parent.width
                        elide: Text.ElideRight
                        text: root.available ? root.sink.description : "No output device"
                        color: Theme.textMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                    }
                }
            }

            Slider {
                id: volumeSlider
                width: parent.width
                from: 0
                to: 1.5
                value: root.available ? root.sink.audio.volume : 0
                enabled: root.available
                onMoved: root.sink.audio.volume = value

                background: Rectangle {
                    x: volumeSlider.leftPadding
                    y: volumeSlider.topPadding + volumeSlider.availableHeight / 2 - height / 2
                    width: volumeSlider.availableWidth
                    height: 6
                    radius: 3
                    color: Theme.surfaceHover

                    Rectangle {
                        width: volumeSlider.visualPosition * parent.width
                        height: parent.height
                        radius: parent.radius
                        color: Theme.accent
                    }
                }

                handle: Rectangle {
                    x: volumeSlider.leftPadding + volumeSlider.visualPosition * (volumeSlider.availableWidth - width)
                    y: volumeSlider.topPadding + volumeSlider.availableHeight / 2 - height / 2
                    width: 16
                    height: 16
                    radius: 8
                    color: Theme.text
                    border.width: 3
                    border.color: Theme.accent
                }
            }

            Text {
                anchors.right: parent.right
                text: root.available ? Math.round(root.sink.audio.volume * 100) + "%" : "Unavailable"
                color: Theme.textMuted
                font.family: Theme.monoFamily
                font.pixelSize: 12
            }
        }
    }
}

