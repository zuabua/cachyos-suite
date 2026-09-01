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
    readonly property string levelSymbol: !available ? "?" : muted ? "×"
        : volumePercent <= 0 ? "○" : volumePercent < 34 ? "◔"
        : volumePercent < 67 ? "◑" : "●"
    readonly property string levelLabel: !available ? "off" : muted ? "mute"
        : volumePercent + "%"

    implicitWidth: 78
    implicitHeight: 28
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
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        height: parent.height
        spacing: Theme.spaceSm

        Item {
            width: 14
            height: parent.height

            Text {
                anchors.centerIn: parent
                text: root.levelSymbol
                color: root.barStatusColor(!root.available ? Theme.textMuted
                    : root.muted ? Theme.danger : root.boosted ? Theme.warning : Theme.sage)
                font.family: Theme.monoFamily
                font.weight: Theme.strongWeight
                font.pixelSize: Theme.barFontSize(12)
            }
        }

        Text {
            width: 32
            anchors.verticalCenter: parent.verticalCenter
            height: parent.height
            verticalAlignment: Text.AlignVCenter
            horizontalAlignment: Text.AlignLeft
            text: root.levelLabel
            color: Theme.monochromeBar ? root.barTextColor
                : !root.available ? Theme.textMuted
                : root.muted ? Theme.danger : root.boosted ? Theme.warning : Theme.textMuted
            font.family: Theme.monoFamily
            font.pixelSize: Theme.barFontSize(10)
            font.weight: feedbackPulse.running || root.muted || root.boosted
                ? Theme.strongWeight : Theme.mediumWeight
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
