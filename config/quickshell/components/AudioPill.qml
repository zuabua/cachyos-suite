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
    implicitHeight: 28
    radius: 14
    color: hover.hovered ? Theme.surfaceHover : "transparent"

    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }

    Row {
        id: content
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        height: parent.height
        spacing: Theme.spaceSm

        Item {
            width: 12
            height: parent.height

            Rectangle {
                anchors.centerIn: parent
                width: 10
                height: 10
                radius: 5
                color: Theme.sage
                visible: root.available && !root.muted
                clip: true

                Rectangle {
                    anchors.right: parent.right
                    width: parent.width / 2
                    height: parent.height
                    color: Theme.surface
                }
            }

            Text {
                anchors.centerIn: parent
                text: root.available ? "×" : "?"
                visible: !root.available || root.muted
                color: root.muted ? Theme.danger : Theme.textMuted
                font.family: Theme.monoFamily
                font.pixelSize: 13
            }
        }

        Text {
            height: parent.height
            verticalAlignment: Text.AlignVCenter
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
