import QtQuick
import Quickshell.Services.Pipewire
import "../theme"

Rectangle {
    id: root

    signal toggled()

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property bool available: sink !== null && sink.audio !== null
    readonly property bool muted: available && sink.audio.muted
    readonly property int volumePercent: available ? Math.round(sink.audio.volume * 100) : 0

    implicitWidth: content.implicitWidth + Theme.spaceLg * 2
    implicitHeight: 30
    radius: 15
    color: hover.hovered ? Theme.surfaceHover : "transparent"

    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }

    Row {
        id: content
        anchors.centerIn: parent
        spacing: Theme.spaceSm

        Text {
            text: !root.available ? "?" : (root.muted ? "×" : (root.volumePercent > 55 ? "●" : "◐"))
            color: root.muted ? Theme.danger : Theme.sage
            font.family: Theme.monoFamily
            font.pixelSize: 13
        }

        Text {
            text: root.available ? root.volumePercent + "%" : "audio"
            color: Theme.text
            font.family: Theme.monoFamily
            font.pixelSize: 12
            font.weight: Font.Medium
        }
    }

    HoverHandler { id: hover }
    TapHandler { onTapped: root.toggled() }
}

