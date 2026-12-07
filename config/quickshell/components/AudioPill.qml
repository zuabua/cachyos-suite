import QtQuick
import Quickshell.Services.Pipewire
import "../theme"

StatusPill {
    id: root

    signal toggled()
    signal volumeAdjusted()

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property bool available: sink !== null && sink.audio !== null
    readonly property bool muted: available && sink.audio.muted
    readonly property int volumePercent: available ? Math.round(sink.audio.volume * 100) : 0
    readonly property bool boosted: available && volumePercent > 100
    readonly property string levelLabel: !available ? "off" : muted ? "mute"
        : String(volumePercent)

    implicitWidth: content.implicitWidth + Theme.spaceSm * 2
    implicitHeight: 26
    accessibleName: root.available
        ? "Audio, " + root.volumePercent + " percent"
            + (root.muted ? ", muted" : root.boosted ? ", boosted" : "")
        : "Audio unavailable"
    tooltip: root.available
        ? (root.muted ? "Output muted" : root.volumePercent + "% output volume"
            + (root.boosted ? " · boosted" : ""))
            + " · scroll to adjust · middle-click to mute"
        : "No audio output · open for details"
    onActivated: root.toggled()

    function adjustVolume(direction) {
        if (!root.available || direction === 0)
            return;
        const next = Math.max(0, Math.min(1.5,
            Math.round((root.sink.audio.volume + direction * 0.05) * 20) / 20));
        if (Math.abs(next - root.sink.audio.volume) < 0.001)
            return;
        root.sink.audio.volume = next;
        feedbackPulse.restart();
        root.volumeAdjusted();
    }

    PwObjectTracker { objects: root.sink !== null ? [root.sink] : [] }

    Timer {
        id: feedbackPulse
        interval: 650
    }

    Row {
        id: content
        anchors.centerIn: parent
        spacing: 5

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            name: !root.available || root.muted ? "mute" : root.volumePercent < 34 ? "volumeLow"
                : root.volumePercent < 67 ? "volumeMid" : "volume"
            size: 16
            color: root.muted ? Theme.danger : root.barTextColor
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.levelLabel
            color: root.barTextColor
            font.family: Theme.fontFamily
            font.pixelSize: Theme.barFontSize(11)
            font.weight: feedbackPulse.running || root.muted || root.boosted
                ? Theme.strongWeight : Theme.mediumWeight
            font.features: ({ "tnum": 1 })
        }
    }

    TapHandler {
        acceptedButtons: Qt.MiddleButton
        enabled: root.available
        onTapped: {
            root.sink.audio.muted = !root.sink.audio.muted;
            feedbackPulse.restart();
            root.volumeAdjusted();
        }
    }

    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        enabled: root.available
        onWheel: function(event) {
            const delta = event.angleDelta.y !== 0 ? event.angleDelta.y : event.pixelDelta.y;
            root.adjustVolume(delta > 0 ? 1 : delta < 0 ? -1 : 0);
            event.accepted = true;
        }
    }

}
