import QtQuick
import Quickshell

// Short, soft sounds from ../sounds. Sounds that answer something the user just
// did ("own") play in quiet mode too; announcements do not. Games stay silent.
Item {
    id: root

    required property var notificationController
    required property var modeController
    property bool enabled: true
    // 0 to 1, on top of the system volume.
    property real volume: 0.7
    property real lastTick: 0
    readonly property string directory: decodeURIComponent(
        Qt.resolvedUrl("../sounds/").toString().replace(/^file:\/\//, ""))

    function play(name, own) {
        if (!enabled || modeController.mode === "game")
            return;
        if (own !== true && notificationController.quiet)
            return;
        if (name === "tick") {
            // A held volume key repeats faster than a tick can be heard.
            if (Date.now() - lastTick < 70)
                return;
            lastTick = Date.now();
        }
        Quickshell.execDetached(["pw-play", "--media-role", "Notification",
            "--volume", volume.toFixed(2),
            directory + name + ".wav"]);
    }

    function setEnabled(value) {
        enabled = value;
        saveCommand.execute(["configure", "--sounds", value ? "on" : "off"]);
    }

    function setVolume(value) {
        volume = Math.max(0, Math.min(1, value));
        volumeSave.restart();
    }

    // Save once the slider rests, and let the new level be heard.
    Timer {
        id: volumeSave
        interval: 300
        onTriggered: {
            saveCommand.execute(["configure", "--sound-volume", Math.round(root.volume * 100)]);
            root.play("notify", true);
        }
    }

    HelperCommand {
        id: loadCommand
        helper: "cozy-notifications"
        onSucceeded: function(value) {
            const settings = value.settings || {};
            root.enabled = settings.sounds !== false;
            const stored = Number(settings.sound_volume);
            root.volume = isNaN(stored) ? 0.7 : Math.max(0, Math.min(1, stored / 100));
        }
    }

    HelperCommand {
        id: saveCommand
        helper: "cozy-notifications"
    }

    Component.onCompleted: loadCommand.execute(["status"])
}
