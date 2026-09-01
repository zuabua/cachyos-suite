import QtQuick
import Quickshell.Services.Mpris

Item {
    id: root

    property string preferredPlayerId: ""
    readonly property var players: Mpris.players.values
    readonly property var currentPlayer: choosePlayer()
    readonly property bool available: currentPlayer !== null

    function playerId(player) {
        return player ? String(player.dbusName || player.identity || player.uniqueId || "") : "";
    }

    function choosePlayer() {
        if (root.preferredPlayerId.length > 0) {
            const preferred = root.players.find(function(player) {
                return root.playerId(player) === root.preferredPlayerId;
            });
            if (preferred)
                return preferred;
        }

        const playing = root.players.find(function(player) { return player.isPlaying; });
        if (playing)
            return playing;

        const withTrack = root.players.find(function(player) {
            return String(player.trackTitle || "").trim().length > 0;
        });
        return withTrack || (root.players.length > 0 ? root.players[0] : null);
    }

    function selectPlayer(player) {
        if (player)
            root.preferredPlayerId = root.playerId(player);
    }

    function reconcilePreferredPlayer() {
        if (root.preferredPlayerId.length === 0)
            return;
        const present = root.players.some(function(player) {
            return root.playerId(player) === root.preferredPlayerId;
        });
        if (!present)
            root.preferredPlayerId = "";
    }

    onPlayersChanged: Qt.callLater(root.reconcilePreferredPlayer)

    function togglePlaying() {
        const player = root.currentPlayer;
        if (!player)
            return;
        if (player.canTogglePlaying)
            player.togglePlaying();
        else if (player.isPlaying && player.canPause)
            player.pause();
        else if (!player.isPlaying && player.canPlay)
            player.play();
    }

    function previous() {
        if (root.currentPlayer && root.currentPlayer.canGoPrevious)
            root.currentPlayer.previous();
    }

    function next() {
        if (root.currentPlayer && root.currentPlayer.canGoNext)
            root.currentPlayer.next();
    }
}
