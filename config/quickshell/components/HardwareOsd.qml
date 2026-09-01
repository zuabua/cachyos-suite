import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import Quickshell.Wayland
import "../theme"

PanelWindow {
    id: root

    required property var targetScreen
    property string mode: "volume"
    property real level: 0
    property bool muted: false
    property bool presented: false
    property string pendingAudioMode: ""

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    readonly property var trackedNodes: [sink, source].filter(function(node) { return node !== null; })
    readonly property string title: mode === "brightness" ? "Brightness"
        : mode === "microphone" ? "Microphone"
        : mode === "quiet" ? "Quiet mode" : "Volume"
    readonly property string symbol: mode === "brightness" ? "☀"
        : mode === "microphone" ? (muted ? "×" : "●")
        : mode === "quiet" ? (muted ? "—" : "●")
        : muted ? "×" : level < 0.34 ? "◔" : level < 0.67 ? "◑" : "●"

    function reveal() {
        root.visible = true;
        root.presented = true;
        hideTimer.restart();
    }

    function showVolume() {
        root.pendingAudioMode = "volume";
        audioRefresh.restart();
    }

    function showMicrophone() {
        root.pendingAudioMode = "microphone";
        audioRefresh.restart();
    }

    function showBrightness() {
        if (!brightnessProcess.running)
            brightnessProcess.exec(["brightnessctl", "-m", "info"]);
    }

    function showQuiet(enabled) {
        root.mode = "quiet";
        root.level = enabled ? 1 : 0;
        root.muted = enabled;
        root.reveal();
    }

    screen: targetScreen
    anchors { bottom: true }
    implicitWidth: 300
    implicitHeight: 138
    exclusiveZone: 0
    color: "transparent"
    visible: false
    mask: Region { item: surface; radius: Theme.styledRadius(18, Theme.radiusMedium) }
    WlrLayershell.namespace: Theme.monochromeBar ? "cozy-osd-flat" : "cozy-osd"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    PwObjectTracker { objects: root.trackedNodes }

    GlassSurface {
        id: surface
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 56
        height: 82
        radius: Theme.styledRadius(18, Theme.radiusMedium)
        color: Theme.surfaceFrostedStrong
        opacity: root.presented ? 1 : 0
        scale: root.presented ? 1 : 0.96

        Behavior on opacity {
            NumberAnimation { duration: Theme.animationFast; easing.type: Easing.OutCubic }
        }
        Behavior on scale {
            NumberAnimation { duration: Theme.animationNormal; easing.type: Easing.OutBack }
        }

        Row {
            anchors.fill: parent
            anchors.margins: Theme.spaceLg
            spacing: Theme.spaceMd

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: 42
                height: 42
                radius: Theme.styledRadius(14, Theme.radiusMedium)
                color: root.muted ? Theme.accentSoft : Theme.surfaceHover

                Text {
                    anchors.centerIn: parent
                    text: root.symbol
                    color: root.muted ? Theme.danger : root.mode === "brightness" ? Theme.accent : Theme.sage
                    font.family: Theme.monoFamily
                    font.pixelSize: Theme.fontSize(15)
                    font.weight: Theme.strongWeight
                }
            }

            Column {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 42 - Theme.spaceMd
                spacing: Theme.spaceSm

                Row {
                    width: parent.width

                    Text {
                        width: parent.width - valueLabel.width
                        text: root.title + (root.muted ? " muted" : "")
                        color: Theme.text
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize(12)
                        font.weight: Theme.strongWeight
                    }

                    Text {
                        id: valueLabel
                        text: root.mode === "quiet" ? (root.muted ? "On" : "Off")
                            : Math.round(root.level * 100) + "%"
                        color: Theme.textMuted
                        font.family: Theme.monoFamily
                        font.weight: Theme.bodyWeight
                        font.pixelSize: Theme.fontSize(11)
                    }
                }

                Rectangle {
                    width: parent.width
                    height: 6
                    radius: 3
                    color: Theme.surface
                    visible: root.mode !== "quiet"

                    Rectangle {
                        width: Math.max(0, Math.min(parent.width, parent.width * root.level))
                        height: parent.height
                        radius: parent.radius
                        color: root.muted ? Theme.danger
                            : root.mode === "brightness" ? Theme.accent : Theme.sage

                        Behavior on width { NumberAnimation { duration: Theme.animationFast } }
                    }
                }
            }
        }
    }

    Timer {
        id: audioRefresh
        interval: 55
        onTriggered: {
            const node = root.pendingAudioMode === "microphone" ? root.source : root.sink;
            if (!node || !node.audio)
                return;
            root.mode = root.pendingAudioMode;
            root.level = Math.max(0, Math.min(1.5, node.audio.volume));
            root.muted = node.audio.muted;
            root.reveal();
        }
    }

    Process {
        id: brightnessProcess
        stdout: StdioCollector {
            onStreamFinished: {
                const match = text.match(/,(\d+(?:\.\d+)?)%,/);
                if (!match)
                    return;
                root.mode = "brightness";
                root.level = Math.max(0, Math.min(1, Number(match[1]) / 100));
                root.muted = false;
                root.reveal();
            }
        }
    }

    Timer {
        id: hideTimer
        interval: 1500
        onTriggered: {
            root.presented = false;
            closeTimer.restart();
        }
    }

    Timer {
        id: closeTimer
        interval: Theme.animationFast
        onTriggered: root.visible = false
    }
}
