import QtQuick
import Quickshell
import Quickshell.Wayland
import "../theme"

// Shown while the desktop is idle and about to lock: a dim, slowly drifting
// clock over the wallpaper. Any movement puts the desktop back.
PanelWindow {
    id: root

    required property var modelData
    required property var session
    required property var wallpaperController
    required property var mediaController
    readonly property bool shown: session.shown
    readonly property var player: mediaController.currentPlayer
    property point firstSeen: Qt.point(-1, -1)

    onShownChanged: {
        firstSeen = Qt.point(-1, -1);
    }

    screen: modelData
    anchors { top: true; bottom: true; left: true; right: true }
    exclusiveZone: 0
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    visible: shown || veil.opacity > 0
    WlrLayershell.namespace: "cozy-ambient"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Rectangle {
        id: veil
        anchors.fill: parent
        color: "black"
        opacity: root.shown ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: root.shown ? 2400 : 350 } }

        Image {
            id: picture
            anchors.fill: parent
            source: {
                const path = root.wallpaperController.selectionFor(root.modelData.name);
                return root.visible && path.length > 0
                    ? "file://" + path.split("/").map(encodeURIComponent).join("/") : "";
            }
            sourceSize.width: 1600
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            opacity: 0.3

            // The picture breathes very slowly, so nothing sits still on the panel.
            SequentialAnimation on scale {
                running: root.shown
                loops: Animation.Infinite
                NumberAnimation { from: 1.0; to: 1.1; duration: 70000; easing.type: Easing.InOutSine }
                NumberAnimation { from: 1.1; to: 1.0; duration: 70000; easing.type: Easing.InOutSine }
            }
        }

        Column {
            id: face
            x: (parent.width - width) / 2
            y: (parent.height - height) / 2
            spacing: 6

            Behavior on x { NumberAnimation { duration: 28000; easing.type: Easing.InOutSine } }
            Behavior on y { NumberAnimation { duration: 28000; easing.type: Easing.InOutSine } }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Qt.formatDateTime(clock.date, "HH:mm")
                color: Theme.text
                opacity: 0.86
                font.family: Theme.fontFamily
                font.pixelSize: Math.round(root.height * 0.15)
                font.weight: Theme.strongWeight
                font.letterSpacing: -2
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Qt.formatDateTime(clock.date, "dddd d MMMM")
                color: Theme.text
                opacity: 0.6
                font.family: Theme.fontFamily
                font.pixelSize: Math.round(root.height * 0.02)
                font.weight: Theme.bodyWeight
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: root.player !== null && root.player.isPlaying
                    && String(root.player.trackTitle || "").length > 0
                topPadding: 14
                text: visible ? root.player.trackTitle
                    + (root.player.trackArtist ? "  ·  " + root.player.trackArtist : "") : ""
                textFormat: Text.PlainText
                color: Theme.accent
                opacity: 0.8
                font.family: Theme.fontFamily
                font.pixelSize: Math.round(root.height * 0.016)
                font.weight: Theme.mediumWeight
            }
        }

        // Wander around the middle of the screen so no pixel keeps the clock.
        Timer {
            id: drift
            interval: 30000
            repeat: true
            running: root.shown
            onTriggered: {
                if (veil.width <= 0)
                    return;
                face.x = (veil.width - face.width) * (0.3 + Math.random() * 0.4);
                face.y = (veil.height - face.height) * (0.25 + Math.random() * 0.45);
            }
        }

        // The pointer rests inside this window when it appears, so only real
        // movement counts as someone coming back.
        HoverHandler {
            onPointChanged: {
                if (!root.shown)
                    return;
                if (root.firstSeen.x < 0)
                    root.firstSeen = point.position;
                else if (Math.abs(point.position.x - root.firstSeen.x)
                        + Math.abs(point.position.y - root.firstSeen.y) > 12)
                    root.session.shown = false;
            }
        }
        TapHandler { onTapped: root.session.shown = false }
    }
}
