pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import Quickshell
import "../theme"

PopupWindow {
    id: root

    required property Item anchorItem
    required property var controller
    readonly property var player: controller.currentPlayer
    property real trackDuration: 0
    property real displayedPosition: 0
    property string artworkUrl: ""
    property string observedPlayerId: ""
    property string observedPlayerName: ""
    property string observedTrackKey: ""
    property string transitionMessage: ""

    function refreshDuration() {
        if (!root.player)
            return;

        let candidate = 0;
        if (root.player.lengthSupported && Number(root.player.length) > 0) {
            candidate = Number(root.player.length);
        } else {
            const metadata = root.player.metadata;
            const rawLength = metadata ? Number(metadata["mpris:length"] || 0) : 0;
            if (rawLength > 0)
                candidate = rawLength / 1000000;
        }

        // Some browser MPRIS implementations briefly drop their duration while
        // processing a seek. Keep the last valid value for the current track.
        if (candidate > 0)
            root.trackDuration = candidate;
    }

    function trackKey() {
        if (!root.player)
            return "";
        return [
            String(root.player.trackTitle || ""),
            String(root.player.trackArtist || ""),
            String(root.player.trackAlbum || ""),
            String(root.player.trackArtUrl || "")
        ].join("\u001f");
    }

    function refreshTrackState(forceReset) {
        if (!root.player) {
            root.trackDuration = 0;
            root.displayedPosition = 0;
            root.observedTrackKey = "";
            root.artworkUrl = "";
            return;
        }
        const key = root.trackKey();
        if (forceReset || key !== root.observedTrackKey) {
            root.trackDuration = 0;
            root.displayedPosition = 0;
            root.observedTrackKey = key;
            root.artworkUrl = "";
            const nextArtwork = String(root.player.trackArtUrl || "");
            Qt.callLater(function() {
                if (root.player && root.trackKey() === key)
                    root.artworkUrl = nextArtwork;
            });
        }
        root.refreshDuration();
        root.syncPosition();
    }

    function playerStillPresent(playerId) {
        for (let index = 0; index < root.controller.players.length; ++index) {
            if (root.controller.playerId(root.controller.players[index]) === playerId)
                return true;
        }
        return false;
    }

    function handlePlayerChange() {
        const previousId = root.observedPlayerId;
        const previousName = root.observedPlayerName;
        const nextId = root.controller.playerId(root.player);
        if (nextId === previousId && nextId.length > 0) {
            root.refreshTrackState(false);
            return;
        }

        root.refreshTrackState(true);
        if (root.player) {
            emptyCloseTimer.stop();
            root.observedPlayerId = nextId;
            root.observedPlayerName = String(root.player.identity || "Media player");
            if (previousId.length > 0) {
                root.transitionMessage = root.playerStillPresent(previousId)
                    ? "Now controlling “" + root.observedPlayerName + "”."
                    : "“" + previousName + "” closed. Switched to “"
                        + root.observedPlayerName + "”.";
                transitionTimer.restart();
            } else {
                root.transitionMessage = "";
            }
            return;
        }

        root.observedPlayerId = "";
        root.observedPlayerName = "";
        root.transitionMessage = previousName.length > 0
            ? "“" + previousName + "” closed. Nothing else is playing."
            : "Nothing is playing.";
        transitionTimer.stop();
        if (root.visible)
            emptyCloseTimer.restart();
    }

    function formatTime(seconds) {
        const safe = Math.max(0, Math.floor(Number(seconds) || 0));
        const minutes = Math.floor(safe / 60);
        const remainder = safe % 60;
        return minutes + ":" + (remainder < 10 ? "0" : "") + remainder;
    }

    function syncPosition() {
        if (root.player && !positionSlider.pressed)
            root.displayedPosition = Math.max(0, Number(root.player.position || 0));
    }

    anchor.item: anchorItem
    anchor.edges: Edges.Bottom | Edges.Right
    anchor.gravity: Edges.Bottom | Edges.Left
    anchor.margins.top: Theme.spaceXl + 6
    implicitWidth: 354
    implicitHeight: Math.max(326, mediaContent.implicitHeight + Theme.spaceLg * 2)
    color: "transparent"
    grabFocus: true

    Shortcut { sequence: "Escape"; onActivated: root.visible = false }

    onVisibleChanged: {
        if (visible) {
            root.refreshTrackState(false);
            if (!root.player)
                emptyCloseTimer.restart();
        } else {
            emptyCloseTimer.stop();
        }
    }

    Component.onCompleted: root.handlePlayerChange()

    Connections {
        target: root.controller
        function onCurrentPlayerChanged() { root.handlePlayerChange(); }
    }

    Connections {
        target: root.player
        ignoreUnknownSignals: true
        function onPositionChanged() { root.syncPosition(); }
        function onMetadataChanged() { root.refreshTrackState(false); }
        function onTrackChanged() { root.refreshTrackState(true); }
        function onPostTrackChanged() { root.refreshTrackState(false); }
    }

    Timer {
        id: transitionTimer
        interval: 4000
        onTriggered: root.transitionMessage = ""
    }

    Timer {
        id: emptyCloseTimer
        interval: 2800
        onTriggered: {
            if (root.player === null)
                root.visible = false;
        }
    }

    Timer {
        interval: 500
        repeat: true
        running: root.visible && root.player !== null && root.player.isPlaying
        onTriggered: {
            root.player.positionChanged();
            root.refreshDuration();
        }
    }

    PopoverSurface {
        shown: root.visible
        strong: true
        anchors.fill: parent
        Column {
            id: mediaContent
            anchors.fill: parent
            anchors.margins: Theme.spaceLg
            spacing: Theme.spaceMd

            FeedbackText {
                width: parent.width
                text: root.player !== null ? root.transitionMessage : ""
            }

            EmptyState {
                width: parent.width
                height: visible ? 190 : 0
                visible: root.player === null
                text: root.transitionMessage.length > 0
                    ? root.transitionMessage : "Nothing is playing."
            }

            Row {
                width: parent.width
                height: visible ? 104 : 0
                visible: root.player !== null
                spacing: Theme.spaceMd

                Rectangle {
                    width: 104
                    height: 104
                    radius: Theme.styledRadius(18, Theme.radiusMedium)
                    color: Theme.surface
                    border.width: 1
                    border.color: Theme.border
                    clip: true

                    Text {
                        anchors.centerIn: parent
                        text: "♪"
                        color: Theme.sage
                        font.pixelSize: Theme.fontSize(34)
                    }

                    Image {
                        id: artwork
                        anchors.fill: parent
                        source: root.artworkUrl
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        cache: true
                        visible: status === Image.Ready
                    }
                }

                Column {
                    width: parent.width - 104 - Theme.spaceMd
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Theme.spaceXs

                    Text {
                        width: parent.width
                        text: root.player ? root.player.identity : "No player"
                        color: Theme.accent
                        elide: Text.ElideRight
                        font.family: Theme.monoFamily
                        font.pixelSize: Theme.fontSize(9)
                        font.weight: Theme.strongWeight
                    }

                    Text {
                        width: parent.width
                        text: root.player && root.player.trackTitle ? root.player.trackTitle : "Unknown track"
                        color: Theme.text
                        elide: Text.ElideRight
                        maximumLineCount: 2
                        wrapMode: Text.Wrap
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize(16)
                        font.weight: Theme.strongWeight
                    }

                    Text {
                        width: parent.width
                        text: root.player && root.player.trackArtist ? root.player.trackArtist : "Unknown artist"
                        color: Theme.textMuted
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.weight: Theme.bodyWeight
                        font.pixelSize: Theme.fontSize(11)
                    }

                    Text {
                        width: parent.width
                        visible: root.player !== null && String(root.player.trackAlbum || "").length > 0
                        text: root.player ? root.player.trackAlbum : ""
                        color: Theme.textMuted
                        opacity: 0.72
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.weight: Theme.bodyWeight
                        font.pixelSize: Theme.fontSize(10)
                    }
                }
            }

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: Theme.spaceLg
                visible: root.player !== null

                Rectangle {
                    width: 42; height: 38
                    radius: Theme.styledRadius(13, Theme.radiusSmall)
                    color: previousHover.hovered ? Theme.surfaceHover : "transparent"
                    opacity: root.player && root.player.canGoPrevious ? 1 : 0.35
                    Text { anchors.centerIn: parent; text: "◀│"; color: Theme.text; font.pixelSize: Theme.fontSize(14) }
                    HoverHandler { id: previousHover }
                    TapHandler { enabled: root.player && root.player.canGoPrevious; onTapped: root.controller.previous() }
                }

                Rectangle {
                    width: 48; height: 42
                    radius: Theme.styledRadius(15, Theme.radiusMedium)
                    color: Theme.accentSoft
                    border.width: 1
                    border.color: Theme.accentBorder
                    opacity: root.player && root.player.canTogglePlaying ? 1 : 0.45
                    Text {
                        anchors.centerIn: parent
                        text: root.player && root.player.isPlaying ? "Ⅱ" : "▶"
                        color: Theme.accent
                        font.family: Theme.monoFamily
                        font.pixelSize: Theme.fontSize(root.player && root.player.isPlaying ? 15 : 13)
                        font.weight: Theme.headingWeight
                    }
                    TapHandler { enabled: root.player !== null; onTapped: root.controller.togglePlaying() }
                }

                Rectangle {
                    width: 42; height: 38
                    radius: Theme.styledRadius(13, Theme.radiusSmall)
                    color: nextHover.hovered ? Theme.surfaceHover : "transparent"
                    opacity: root.player && root.player.canGoNext ? 1 : 0.35
                    Text { anchors.centerIn: parent; text: "│▶"; color: Theme.text; font.pixelSize: Theme.fontSize(14) }
                    HoverHandler { id: nextHover }
                    TapHandler { enabled: root.player && root.player.canGoNext; onTapped: root.controller.next() }
                }
            }

            MediaVisualizer {
                width: parent.width
                visible: root.player !== null
                active: root.visible && root.player !== null && root.player.isPlaying
            }

            Column {
                width: parent.width
                spacing: 2
                visible: root.player !== null && root.trackDuration > 0

                Slider {
                    id: positionSlider
                    width: parent.width
                    height: 24
                    from: 0
                    to: Math.max(1, root.trackDuration)
                    value: Math.min(to, root.displayedPosition)
                    enabled: root.player !== null && root.player.canSeek && root.player.positionSupported
                    onMoved: root.displayedPosition = value
                    onPressedChanged: {
                        if (!pressed && root.player) {
                            root.player.position = value;
                            Qt.callLater(root.syncPosition);
                        }
                    }
                    background: Rectangle {
                        x: positionSlider.leftPadding
                        y: positionSlider.topPadding + positionSlider.availableHeight / 2 - height / 2
                        width: positionSlider.availableWidth
                        height: 5
                        radius: 3
                        color: Theme.surfaceHover
                        Rectangle {
                            width: positionSlider.visualPosition * parent.width
                            height: parent.height
                            radius: parent.radius
                            color: Theme.sage
                        }
                    }
                    handle: Rectangle {
                        x: positionSlider.leftPadding + positionSlider.visualPosition * (positionSlider.availableWidth - width)
                        y: positionSlider.topPadding + positionSlider.availableHeight / 2 - height / 2
                        width: 13; height: 13; radius: 7
                        color: Theme.text
                        border.width: 3
                        border.color: Theme.sage
                    }
                }

                Item {
                    width: parent.width
                    height: 14
                    Text {
                        anchors.left: parent.left
                        text: root.formatTime(root.displayedPosition)
                        color: Theme.textMuted
                        font.family: Theme.monoFamily
                        font.weight: Theme.bodyWeight
                        font.pixelSize: Theme.fontSize(9)
                    }
                    Text {
                        anchors.right: parent.right
                        text: root.formatTime(root.trackDuration)
                        color: Theme.textMuted
                        font.family: Theme.monoFamily
                        font.weight: Theme.bodyWeight
                        font.pixelSize: Theme.fontSize(9)
                    }
                }
            }

            Column {
                width: parent.width
                spacing: Theme.spaceXs
                visible: root.player !== null && root.player.volumeSupported

                Row {
                    width: parent.width
                    Text { text: "Player volume"; color: Theme.textMuted; font.family: Theme.fontFamily; font.weight: Theme.bodyWeight; font.pixelSize: Theme.fontSize(10) }
                    Text {
                        width: parent.width - implicitWidth
                        horizontalAlignment: Text.AlignRight
                        text: root.player ? Math.round(root.player.volume * 100) + "%" : "--"
                        color: Theme.textMuted
                        font.family: Theme.monoFamily
                        font.weight: Theme.bodyWeight
                        font.pixelSize: Theme.fontSize(9)
                    }
                }

                Slider {
                    id: playerVolume
                    width: parent.width
                    height: 24
                    from: 0; to: 1
                    value: root.player ? root.player.volume : 0
                    onMoved: { if (root.player) root.player.volume = value; }
                    background: Rectangle {
                        x: playerVolume.leftPadding
                        y: playerVolume.topPadding + playerVolume.availableHeight / 2 - height / 2
                        width: playerVolume.availableWidth
                        height: 5; radius: 3
                        color: Theme.surfaceHover
                        Rectangle { width: playerVolume.visualPosition * parent.width; height: parent.height; radius: parent.radius; color: Theme.accent }
                    }
                    handle: Rectangle {
                        x: playerVolume.leftPadding + playerVolume.visualPosition * (playerVolume.availableWidth - width)
                        y: playerVolume.topPadding + playerVolume.availableHeight / 2 - height / 2
                        width: 13; height: 13; radius: 7
                        color: Theme.text
                        border.width: 3
                        border.color: Theme.accent
                    }
                }
            }

            Column {
                width: parent.width
                spacing: Theme.spaceXs
                visible: root.controller.players.length > 1

                Text {
                    text: "Players"
                    color: Theme.textMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize(10)
                    font.weight: Theme.strongWeight
                }

                Repeater {
                    model: root.controller.players
                    Rectangle {
                        id: playerRow
                        required property var modelData
                        width: parent.width
                        height: 30
                        radius: Theme.styledRadius(10, Theme.radiusSmall)
                        color: modelData === root.player ? Theme.accentSoft : playerHover.hovered ? Theme.surfaceHover : "transparent"
                        Text {
                            anchors.left: parent.left
                            anchors.leftMargin: Theme.spaceSm
                            anchors.right: parent.right
                            anchors.rightMargin: Theme.spaceSm
                            anchors.verticalCenter: parent.verticalCenter
                            text: playerRow.modelData.identity
                            elide: Text.ElideRight
                            color: playerRow.modelData === root.player ? Theme.accent : Theme.text
                            font.family: Theme.fontFamily
                            font.weight: Theme.bodyWeight
                            font.pixelSize: Theme.fontSize(10)
                        }
                        HoverHandler { id: playerHover }
                        TapHandler { onTapped: root.controller.selectPlayer(playerRow.modelData) }
                    }
                }
            }
        }
    }
}
