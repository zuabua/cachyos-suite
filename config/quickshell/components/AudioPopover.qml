pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Services.Pipewire
import "../theme"

PopupWindow {
    id: root

    required property Item anchorItem
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    readonly property bool pipewireReady: Pipewire.ready
    readonly property bool available: sink !== null && sink.audio !== null
    readonly property bool sourceAvailable: source !== null && source.audio !== null
    readonly property var nodes: Pipewire.nodes.values
    readonly property var outputDevices: audioDevices(true, false)
    readonly property var inputDevices: audioDevices(false, false)
    readonly property var applicationStreams: audioDevices(false, true)
    property var pendingOutput: null
    property var pendingInput: null
    property string feedback: ""
    property bool feedbackError: false
    property bool audioStateObserved: false
    property var observedSink: null
    property var observedSource: null

    function audioDevices(sinks, streams) {
        const matches = root.nodes.filter(function(node) {
            if (node === null || node.audio === null)
                return false;
            if (streams)
                return node.isStream && (node.type & PwNodeType.AudioOutStream) !== 0;
            return (node.type & (sinks ? PwNodeType.AudioSink : PwNodeType.AudioSource)) !== 0
                && (node.type & PwNodeType.Stream) === 0
                && node.properties["media.class"] === (sinks ? "Audio/Sink" : "Audio/Source");
        });
        const unique = matches.filter(function(node, index, array) {
            const key = String(node.description || node.name || "").trim().toLowerCase();
            for (let previous = 0; previous < index; previous++) {
                const previousKey = String(array[previous].description || array[previous].name || "")
                    .trim().toLowerCase();
                if (previousKey === key)
                    return false;
            }
            return true;
        });
        unique.sort(function(left, right) {
            const current = sinks ? root.sink : streams ? null : root.source;
            if (left === current) return -1;
            if (right === current) return 1;
            return root.nodeTitle(left).localeCompare(root.nodeTitle(right));
        });
        return unique;
    }

    function nodeTitle(node) {
        if (node === null)
            return "Unavailable device";
        const nickname = String(node.nickname || "").trim();
        if (nickname.length > 0)
            return nickname;
        const product = String(node.properties["device.product.name"] || "").trim();
        if (product.length > 0)
            return product;
        return String(node.description || node.name || "Audio device");
    }

    function deviceDetail(node) {
        if (node === null)
            return "Not available";
        const properties = node.properties || {};
        const api = String(properties["device.api"] || "").toLowerCase();
        const bus = String(properties["device.bus"] || "").toLowerCase();
        const name = String(node.name || "").toLowerCase();
        const profile = String(properties["device.profile.description"]
            || properties["api.bluez5.profile"] || "").trim();
        if (api.indexOf("bluez") >= 0 || name.indexOf("bluez") >= 0)
            return profile.length > 0 ? "Bluetooth · " + profile : "Bluetooth audio";
        if (bus === "usb" || name.indexOf("usb") >= 0)
            return "USB audio";
        if (name.indexOf("hdmi") >= 0)
            return "HDMI / DisplayPort";
        if (api === "alsa" && bus === "pci")
            return "Built-in audio";
        return api.length > 0 ? api.toUpperCase() + " audio" : "Audio device";
    }

    function showFeedback(message, error) {
        root.feedback = message;
        root.feedbackError = error;
        feedbackTimer.restart();
    }

    function containsNode(devices, node) {
        if (node === null)
            return false;
        for (let index = 0; index < devices.length; ++index) {
            if (devices[index] === node)
                return true;
        }
        return false;
    }

    function reconcilePendingAudio() {
        if (root.pendingOutput !== null
                && !root.containsNode(root.outputDevices, root.pendingOutput)) {
            const name = root.nodeTitle(root.pendingOutput);
            root.pendingOutput = null;
            outputSwitchTimer.stop();
            root.showFeedback("“" + name + "” disconnected before the output switch completed.", true);
        }
        if (root.pendingInput !== null
                && !root.containsNode(root.inputDevices, root.pendingInput)) {
            const name = root.nodeTitle(root.pendingInput);
            root.pendingInput = null;
            inputSwitchTimer.stop();
            root.showFeedback("“" + name + "” disconnected before the microphone switch completed.", true);
        }
    }

    function selectOutput(node) {
        if (!root.pipewireReady || node === null || !node.ready) {
            root.showFeedback("That output is no longer available.", true);
            return;
        }
        if (node === root.sink)
            return;
        root.pendingOutput = node;
        root.feedback = "Switching output to “" + root.nodeTitle(node) + "”…";
        root.feedbackError = false;
        feedbackTimer.stop();
        Pipewire.preferredDefaultAudioSink = node;
        outputSwitchTimer.restart();
    }

    function selectInput(node) {
        if (!root.pipewireReady || node === null || !node.ready) {
            root.showFeedback("That microphone is no longer available.", true);
            return;
        }
        if (node === root.source)
            return;
        root.pendingInput = node;
        root.feedback = "Switching microphone to “" + root.nodeTitle(node) + "”…";
        root.feedbackError = false;
        feedbackTimer.stop();
        Pipewire.preferredDefaultAudioSource = node;
        inputSwitchTimer.restart();
    }

    anchor.item: anchorItem
    anchor.edges: Edges.Bottom | Edges.Right
    anchor.gravity: Edges.Bottom | Edges.Left
    anchor.margins.bottom: -Theme.popoverGap
    implicitWidth: 360
    implicitHeight: 560
    color: "transparent"
    grabFocus: true

    Shortcut { sequence: "Escape"; onActivated: root.visible = false }

    onOutputDevicesChanged: root.reconcilePendingAudio()
    onInputDevicesChanged: root.reconcilePendingAudio()
    onPipewireReadyChanged: {
        if (!root.audioStateObserved)
            return;
        if (!root.pipewireReady) {
            root.pendingOutput = null;
            root.pendingInput = null;
            outputSwitchTimer.stop();
            inputSwitchTimer.stop();
        } else {
            root.showFeedback("Audio service reconnected. Device controls are ready again.", false);
        }
    }

    Component.onCompleted: {
        root.observedSink = root.sink;
        root.observedSource = root.source;
        root.audioStateObserved = true;
    }

    PwObjectTracker { objects: root.nodes }

    Connections {
        target: Pipewire
        function onDefaultAudioSinkChanged() {
            if (root.pendingOutput !== null && root.sink === root.pendingOutput) {
                const name = root.nodeTitle(root.pendingOutput);
                root.pendingOutput = null;
                outputSwitchTimer.stop();
                root.showFeedback("Output switched to “" + name + "”.", false);
            } else if (root.audioStateObserved && root.observedSink !== root.sink) {
                if (root.sink === null)
                    root.showFeedback("The active output disconnected. Connect an audio device to continue.", true);
                else if (root.observedSink !== null)
                    root.showFeedback("Output changed to “" + root.nodeTitle(root.sink) + "” after the previous device disappeared.", false);
            }
            root.observedSink = root.sink;
        }
        function onDefaultAudioSourceChanged() {
            if (root.pendingInput !== null && root.source === root.pendingInput) {
                const name = root.nodeTitle(root.pendingInput);
                root.pendingInput = null;
                inputSwitchTimer.stop();
                root.showFeedback("Microphone switched to “" + name + "”.", false);
            } else if (root.audioStateObserved && root.observedSource !== root.source) {
                if (root.source === null)
                    root.showFeedback("The active microphone disconnected. Connect one to restore input.", true);
                else if (root.observedSource !== null)
                    root.showFeedback("Microphone changed to “" + root.nodeTitle(root.source) + "” after the previous device disappeared.", false);
            }
            root.observedSource = root.source;
        }
    }

    Timer {
        id: outputSwitchTimer
        interval: 5000
        onTriggered: {
            root.pendingOutput = null;
            root.showFeedback("The output did not switch. Check that the device is still connected.", true);
        }
    }

    Timer {
        id: inputSwitchTimer
        interval: 5000
        onTriggered: {
            root.pendingInput = null;
            root.showFeedback("The microphone did not switch. Check its connection and permissions.", true);
        }
    }

    Timer {
        id: feedbackTimer
        interval: 5000
        onTriggered: root.feedback = ""
    }

    PopoverSurface {
        id: surface
        shown: root.visible
        anchors.fill: parent
        Flickable {
            anchors.fill: parent
            anchors.margins: Theme.spaceLg
            contentWidth: width
            contentHeight: audioContent.height
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            flickableDirection: Flickable.VerticalFlick

            ScrollBar.vertical: ScrollBar {
                policy: ScrollBar.AsNeeded
                width: 5
            }

            Column {
                id: audioContent
                width: parent.width
                spacing: Theme.spaceMd

                Item {
                width: parent.width
                height: 40

                Rectangle {
                    id: muteButton
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    width: 38
                    height: 38
                    radius: Theme.radiusMedium
                    color: Theme.surfaceHover

                    Text {
                        anchors.centerIn: parent
                        text: Theme.icon(root.available && root.sink.audio.muted ? "mute" : "volume")
                        font.family: Theme.iconFamily
                        color: root.available && root.sink.audio.muted ? Theme.danger : Theme.accent
                        font.pixelSize: Theme.fontSize(20)
                    }

                    TapHandler {
                        enabled: root.available
                        onTapped: root.sink.audio.muted = !root.sink.audio.muted
                    }
                }

                Column {
                    anchors.left: muteButton.right
                    anchors.leftMargin: Theme.spaceMd
                    anchors.right: percentage.left
                    anchors.rightMargin: Theme.spaceMd
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 3

                    Text {
                        text: "Sound"
                        color: Theme.text
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize(16)
                        font.weight: Theme.strongWeight
                    }

                    Text {
                        width: parent.width
                        elide: Text.ElideRight
                        text: !root.pipewireReady ? "PipeWire is unavailable"
                            : root.available ? root.nodeTitle(root.sink) : "No output device"
                        color: Theme.textMuted
                        font.family: Theme.fontFamily
                        font.weight: Theme.bodyWeight
                        font.pixelSize: Theme.fontSize(12)
                    }
                }

                Text {
                    id: percentage
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.available ? Math.round(root.sink.audio.volume * 100) + "%" : "--"
                    color: Theme.textMuted
                    font.family: Theme.fontFamily
                    font.weight: Theme.bodyWeight
                    font.pixelSize: Theme.fontSize(12)
                }
                }

                Rectangle {
                    width: parent.width
                    height: visible ? feedbackText.implicitHeight + Theme.spaceSm * 2 : 0
                    visible: !root.pipewireReady || root.feedback.length > 0
                    radius: Theme.radiusSmall
                    color: root.feedbackError || !root.pipewireReady ? Theme.surface : Theme.accentSoft
                    border.width: 1
                    border.color: root.feedbackError || !root.pipewireReady
                        ? Theme.danger : Theme.accentBorder

                    Text {
                        id: feedbackText
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.leftMargin: Theme.spaceSm
                        anchors.rightMargin: Theme.spaceSm
                        anchors.verticalCenter: parent.verticalCenter
                        text: !root.pipewireReady
                            ? "PipeWire is not responding. Audio controls will return when the user service reconnects."
                            : root.feedback
                        wrapMode: Text.Wrap
                        color: root.feedbackError || !root.pipewireReady ? Theme.danger : Theme.accent
                        font.family: Theme.fontFamily
                        font.weight: Theme.bodyWeight
                        font.pixelSize: Theme.fontSize(9)
                    }
                }

                Text {
                    text: "Master output volume"
                    color: Theme.textMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize(10)
                    font.weight: Theme.strongWeight
                }

                CozySlider {
                id: volumeSlider
                width: parent.width
                height: 30
                from: 0
                to: 1.5
                value: root.available ? root.sink.audio.volume : 0
                enabled: root.available
                onMoved: root.sink.audio.volume = value

                background: Rectangle {
                    x: volumeSlider.leftPadding
                    y: volumeSlider.topPadding + volumeSlider.availableHeight / 2 - height / 2
                    width: volumeSlider.availableWidth
                    height: 6
                    radius: 3
                    color: Theme.surfaceHover

                    Rectangle {
                        width: volumeSlider.visualPosition * parent.width
                        height: parent.height
                        radius: parent.radius
                        color: Theme.accent
                    }
                }

                handle: Rectangle {
                    x: volumeSlider.leftPadding + volumeSlider.visualPosition * (volumeSlider.availableWidth - width)
                    y: volumeSlider.topPadding + volumeSlider.availableHeight / 2 - height / 2
                    width: 16
                    height: 16
                    radius: Theme.radiusSmall
                    color: Theme.text
                    border.width: 3
                    border.color: Theme.accent
                }
                }

                Text {
                    text: "Output"
                    color: Theme.textMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize(10)
                    font.weight: Theme.strongWeight
                }

                Column {
                    width: parent.width
                    spacing: Theme.spaceXs

                    Repeater {
                        model: root.outputDevices

                        AudioDeviceRow {
                            required property var modelData
                            width: parent.width
                            node: modelData
                            title: root.nodeTitle(modelData)
                            detail: root.deviceDetail(modelData)
                            selected: modelData === root.sink
                            busy: modelData === root.pendingOutput
                            onActivated: root.selectOutput(modelData)
                        }
                    }

                    Text {
                        width: parent.width
                        visible: root.pipewireReady && root.outputDevices.length === 0
                        text: "No output devices are available. Check the cable, Bluetooth connection, or PipeWire service."
                        wrapMode: Text.Wrap
                        color: Theme.textMuted
                        font.family: Theme.fontFamily
                        font.weight: Theme.bodyWeight
                        font.pixelSize: Theme.fontSize(9)
                    }
                }

                Text {
                    text: "Microphone"
                    color: Theme.textMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize(10)
                    font.weight: Theme.strongWeight
                }

                Item {
                    width: parent.width
                    height: 38

                    Text {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 82
                        text: root.sourceAvailable ? root.nodeTitle(root.source) : "No input device"
                        color: Theme.text
                        font.family: Theme.fontFamily
                        font.weight: Theme.bodyWeight
                        font.pixelSize: Theme.fontSize(11)
                        elide: Text.ElideRight
                    }

                    Text {
                        anchors.right: micMute.left
                        anchors.rightMargin: Theme.spaceSm
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.sourceAvailable ? Math.round(root.source.audio.volume * 100) + "%" : "--"
                        color: Theme.textMuted
                        font.family: Theme.fontFamily
                        font.weight: Theme.bodyWeight
                        font.pixelSize: Theme.fontSize(10)
                    }

                    Text {
                        id: micMute
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        text: Theme.icon(root.sourceAvailable && root.source.audio.muted ? "micOff" : "mic")
                        font.family: Theme.iconFamily
                        color: root.sourceAvailable && root.source.audio.muted ? Theme.danger : Theme.accent
                        font.pixelSize: Theme.fontSize(15)

                        TapHandler {
                            enabled: root.sourceAvailable
                            onTapped: root.source.audio.muted = !root.source.audio.muted
                        }
                    }
                }

                CozySlider {
                    id: microphoneSlider
                    width: parent.width
                    from: 0
                    to: 1.5
                    value: root.sourceAvailable ? root.source.audio.volume : 0
                    enabled: root.sourceAvailable
                    onMoved: root.source.audio.volume = value

                    background: Rectangle {
                        x: microphoneSlider.leftPadding
                        y: microphoneSlider.topPadding + microphoneSlider.availableHeight / 2 - height / 2
                        width: microphoneSlider.availableWidth
                        height: 6
                        radius: 3
                        color: Theme.surfaceHover

                        Rectangle {
                            width: microphoneSlider.visualPosition * parent.width
                            height: parent.height
                            radius: parent.radius
                            color: Theme.accent
                        }
                    }
                }

                Column {
                    width: parent.width
                    spacing: Theme.spaceXs

                    Repeater {
                        model: root.inputDevices

                        AudioDeviceRow {
                            required property var modelData
                            width: parent.width
                            node: modelData
                            title: root.nodeTitle(modelData)
                            detail: root.deviceDetail(modelData)
                            selected: modelData === root.source
                            busy: modelData === root.pendingInput
                            onActivated: root.selectInput(modelData)
                        }
                    }

                    Text {
                        width: parent.width
                        visible: root.pipewireReady && root.inputDevices.length === 0
                        text: "No microphone is available. Check its connection and application permissions."
                        wrapMode: Text.Wrap
                        color: Theme.textMuted
                        font.family: Theme.fontFamily
                        font.weight: Theme.bodyWeight
                        font.pixelSize: Theme.fontSize(9)
                    }
                }

                Text {
                    text: "Applications"
                    color: Theme.textMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize(10)
                    font.weight: Theme.strongWeight
                }

                Column {
                    width: parent.width
                    spacing: Theme.spaceXs

                    Repeater {
                        model: root.applicationStreams
                        AudioStreamRow {
                            required property var modelData
                            width: parent.width
                            stream: modelData
                        }
                    }

                    Text {
                        width: parent.width
                        visible: root.applicationStreams.length === 0
                        text: "No active application audio"
                        color: Theme.textMuted
                        font.family: Theme.fontFamily
                        font.weight: Theme.bodyWeight
                        font.pixelSize: Theme.fontSize(10)
                    }
                }
            }
        }
    }
}
