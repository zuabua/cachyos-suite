import QtQuick
import "../theme"

// While a song plays, the accent color drifts toward its cover.
Item {
    id: root

    required property var mediaController
    required property var themeController
    readonly property var player: mediaController.currentPlayer
    readonly property string art: themeController.options.musicTint !== false
        && player && player.isPlaying ? String(player.trackArtUrl || "") : ""
    property string asked: ""

    onArtChanged: {
        // A pause should not snap the colors back at once; a skipped track
        // should not flash the wallpaper color in between.
        settle.interval = art.length > 0 ? 700 : 5000;
        settle.restart();
    }

    Timer {
        id: settle
        onTriggered: {
            if (root.art.length === 0) {
                Theme.tint = "";
            } else if (!command.running) {
                root.asked = root.art;
                command.execute(["accent", root.art]);
            } else {
                restart();
            }
        }
    }

    HelperCommand {
        id: command
        helper: "cozy-theme"
        onSucceeded: function(value) {
            if (root.asked === root.art)
                Theme.tint = String(value.accent || "");
        }
    }
}
