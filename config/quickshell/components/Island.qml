pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Notifications
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Wayland
import Quickshell.Widgets
import "../theme"

// The clock comes alive: volume, notifications, devices, screenshots, new songs,
// and the day's greeting unfold from the clock's own glass and fold back into it. The window only exists while it has
// something to say, so it never sits above a fullscreen game.
PanelWindow {
    id: root

    required property var targetScreen
    required property Item restItem
    required property bool restVisible
    required property var notificationService
    required property var mediaController
    required property var modeController
    required property var batteryController
    required property var storageController
    required property var sounds
    required property var morning
    required property var timers
    required property color restColor
    property bool announces: true

    property string mode: "volume"
    property real level: 0
    property bool muted: false
    property string pendingAudioMode: ""
    property bool osdActive: false
    property var currentNotification: null
    property bool mediaActive: false
    // { icon, title, detail, tone, value, image, volume }: one short announcement.
    property var event: null
    property var greeting: null
    property int captureSerial: 0
    readonly property string capturePath: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/cozy/capture.png"
    readonly property bool busyElsewhere: fullscreen || modeController.mode === "game"
    property string lastTrack: ""
    property bool settled: false
    property bool open: false
    property string shownKind: ""

    signal mediaRequested()
    signal audioRequested()

    readonly property string kind: osdActive ? "osd"
        : currentNotification !== null ? "notification"
        : greeting !== null ? "morning"
        : event !== null ? "event"
        : mediaActive ? "media" : ""
    // The bar hides its clock only once this window is really on screen.
    readonly property bool covering: visible && backingWindowVisible
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    readonly property var player: mediaController.currentPlayer
    readonly property bool fullscreen: Hyprland.focusedWorkspace !== null
        && Hyprland.focusedWorkspace.hasFullscreen
    readonly property string track: player && player.isPlaying
        && String(player.trackTitle || "").length > 0
        ? player.trackTitle + "\n" + (player.trackArtist || "") : ""
    readonly property string title: mode === "brightness" ? "Brightness"
        : mode === "microphone" ? "Microphone"
        : mode === "quiet" ? "Quiet mode" : "Volume"

    function showVolume() {
        root.sounds.play("tick", true);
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
        root.level = enabled ? 1 : 0;
        root.muted = enabled;
        root.showOsd("quiet");
    }

    function showOsd(kindOfLevel) {
        root.mode = kindOfLevel;
        root.osdActive = true;
        osdTimer.restart();
    }

    function showNotification(notification) {
        const critical = notification.urgency === NotificationUrgency.Critical;
        if (!root.announces || (root.notificationService.quiet && !critical)
                || (root.fullscreen && !critical))
            return;
        root.currentNotification = notification;
        root.sounds.play(notification.appName === "Cozy Pomodoro" ? "complete"
            : notification.appName === "Cozy Power" ? "low" : "notify", critical);
        notificationTimer.interval = critical ? 8000
            : notification.expireTimeout > 0
                ? Math.max(2500, Math.min(10000, notification.expireTimeout)) : 5000;
        notificationTimer.restart();
    }

    function showEvent(next, sound, own) {
        if (!root.announces || (own !== true && root.busyElsewhere))
            return;
        root.event = next;
        eventTimer.interval = next.image ? 6500 : next.lasting ? 8000 : 3200;
        eventTimer.restart();
        if (sound.length > 0)
            root.sounds.play(sound, own);
    }

    function showCapture(savedOrCopied) {
        root.captureSerial += 1;
        root.showEvent({ "image": true, "title": savedOrCopied === "saved"
            ? "Screenshot saved" : "Screenshot copied",
            "detail": "Click to draw on it · drag it anywhere" }, "capture", true);
    }

    function deviceIcon(kind) {
        const value = String(kind || "");
        return value.indexOf("audio") === 0 ? "headphones"
            : value.indexOf("mouse") >= 0 ? "mouse"
            : value.indexOf("keyboard") >= 0 ? "keyboard"
            : value.indexOf("phone") >= 0 ? "phone" : "bluetooth";
    }

    function requestGreeting() {
        // Asking marks the day as greeted, so only ask when it can be shown.
        if (root.announces && !root.busyElsewhere)
            root.morning.check();
    }

    function weatherIcon(weather) {
        const code = weather.code;
        return code === 0 || code === 1 ? (weather.night ? "night" : "sunny")
            : code === 2 ? "partlyCloudy"
            : code === 3 ? "cloudy"
            : code === 45 || code === 48 ? "fog"
            : code >= 71 && code <= 77 || code === 85 || code === 86 ? "snowy"
            : code >= 95 ? "lightning" : "rainy";
    }

    function focusSummary(focus) {
        const minutes = Math.round(focus.seconds / 60);
        const hours = Math.floor(minutes / 60);
        const length = hours > 0 ? hours + " h" + (minutes % 60 > 0 ? " " + minutes % 60 + " min" : "")
            : minutes + " min";
        return "Yesterday you focused for " + length + " over " + focus.sessions
            + (focus.sessions === 1 ? " session" : " sessions");
    }

    function hideToast() {
        notificationTimer.stop();
        root.currentNotification = null;
    }

    onKindChanged: {
        if (kind.length > 0) {
            closeTimer.stop();
            shownKind = kind;
            visible = true;
            openTimer.restart();
        } else {
            openTimer.stop();
            open = false;
            closeTimer.restart();
        }
    }

    onTrackChanged: if (track.length > 0) trackTimer.restart()

    screen: targetScreen
    anchors { top: true }
    implicitWidth: 460
    implicitHeight: 190
    exclusiveZone: 0
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    visible: false
    mask: Region { item: surface; radius: surface.radius }
    WlrLayershell.namespace: "cozy-island"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    PwObjectTracker {
        objects: [root.sink, root.source].filter(function(node) { return node !== null; })
    }

    Connections {
        target: root.notificationService
        function onNotification(notification) { root.showNotification(notification); }
    }

    Connections {
        target: root.morning
        function onGreet(value) {
            if (!root.announces)
                return;
            root.greeting = value;
            greetingTimer.restart();
            root.sounds.play("morning");
        }
    }

    Connections {
        target: root.timers
        function onFinished(label) {
            root.showEvent({ "icon": "bell", "title": label === "Timer" ? "Time is up" : label,
                "detail": "Timer finished", "lasting": true }, "complete", true);
        }
    }

    Connections {
        target: root.notificationService
        function onSharingChanged() {
            const sharing = root.notificationService.sharing;
            root.showEvent({ "icon": sharing ? "bellOff" : "bell",
                "title": sharing ? "Sharing your screen" : "Screen sharing ended",
                "detail": sharing ? "Notifications stay hidden until you stop" : "Notifications are back" },
                "", true);
        }
    }

    Connections {
        target: root.storageController
        function onVolumeAdded(volume) {
            root.showEvent({ "icon": "usb", "title": String(volume.name || "Removable drive"),
                "detail": "Connected · click to open", "volume": volume }, "connect");
        }
    }

    Connections {
        target: UPower
        enabled: root.settled && root.batteryController.available
        function onOnBatteryChanged() {
            root.showEvent({ "icon": UPower.onBattery ? "battery" : "plug",
                "title": UPower.onBattery ? "On battery" : "Charging",
                "value": root.batteryController.percentage,
                "detail": UPower.onBattery ? "Charger unplugged" : "Charger connected" },
                UPower.onBattery ? "unplug" : "plug");
        }
    }

    Instantiator {
        model: root.announces ? Bluetooth.devices : null

        QtObject {
            id: watched
            required property var modelData
            readonly property bool connected: modelData.connected
            // Headphones report their battery a moment after connecting.
            property Timer announce: Timer {
                interval: 1400
                onTriggered: root.showEvent({ "icon": root.deviceIcon(watched.modelData.icon),
                    "title": watched.modelData.name || watched.modelData.deviceName || "Bluetooth device",
                    "detail": watched.connected ? "Connected" : "Disconnected",
                    "value": watched.connected && watched.modelData.batteryAvailable
                        ? Math.round(watched.modelData.battery * 100) : -1 },
                    watched.connected ? "connect" : "disconnect")
            }
            onConnectedChanged: {
                if (!root.settled)
                    return;
                announce.interval = connected ? 1400 : 50;
                announce.restart();
            }
        }
    }

    Connections {
        target: root.currentNotification
        ignoreUnknownSignals: true
        function onClosed(reason) { root.hideToast(); }
    }

    GlassSurface {
        id: surface

        readonly property real wantedWidth: root.shownKind === "notification" ? 400
            : root.shownKind === "morning" ? 420
            : root.shownKind === "event" ? 330
            : root.shownKind === "media" ? 340 : 280
        readonly property real wantedHeight: root.shownKind === "notification"
            ? (notificationLoader.item ? notificationLoader.item.height : 88)
            : root.shownKind === "morning" ? greetingCard.implicitHeight
            : root.shownKind === "event" ? 58
            : root.shownKind === "media" ? 62 : 42

        anchors.horizontalCenter: parent.horizontalCenter
        y: root.restItem.y
        width: root.open ? wantedWidth : root.restItem.width
        height: root.open ? wantedHeight : root.restItem.height
        radius: root.open ? Math.min(22, height / 2) : Theme.radiusMedium
        lit: root.open && root.shownKind !== "osd"
        clip: true
        color: root.open ? Theme.surfaceFrostedStrong : root.restColor
        border.color: root.shownKind === "notification" && root.currentNotification !== null
            && root.currentNotification.urgency === NotificationUrgency.Critical
            ? Theme.danger
            : root.shownKind === "notification" && root.currentNotification !== null
                && root.currentNotification.appName === "Cozy Power" ? Theme.warning : Theme.border
        opacity: root.open || root.restVisible ? 1 : 0

        Behavior on width { NumberAnimation { duration: 260; easing.type: Easing.OutExpo } }
        Behavior on height { NumberAnimation { duration: 260; easing.type: Easing.OutExpo } }
        Behavior on radius { NumberAnimation { duration: 180 } }
        Behavior on color { ColorAnimation { duration: 180 } }
        Behavior on opacity { NumberAnimation { duration: 160 } }

        HoverHandler {
            id: hover
            onHoveredChanged: {
                if (hovered) {
                    notificationTimer.stop();
                    mediaTimer.stop();
                    eventTimer.stop();
                    greetingTimer.stop();
                } else {
                    if (root.currentNotification !== null)
                        notificationTimer.restart();
                    if (root.mediaActive)
                        mediaTimer.restart();
                    if (root.event !== null)
                        eventTimer.restart();
                    if (root.greeting !== null)
                        greetingTimer.restart();
                }
            }
        }

        TapHandler {
            onTapped: {
                if (root.shownKind === "notification") {
                    root.hideToast();
                } else if (root.shownKind === "morning") {
                    root.greeting = null;
                } else if (root.shownKind === "event") {
                    const shown = root.event;
                    root.event = null;
                    if (shown !== null && shown.image)
                        Quickshell.execDetached(["swappy", "-f", root.capturePath]);
                    else if (shown !== null && shown.volume)
                        root.storageController.open(shown.volume);
                } else if (root.shownKind === "media") {
                    root.mediaActive = false;
                    root.mediaRequested();
                } else if (root.mode === "volume") {
                    root.osdActive = false;
                    root.audioRequested();
                }
            }
        }

        // Level: the glass itself is the meter.
        Item {
            anchors.fill: parent
            opacity: root.open && root.shownKind === "osd" ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: Theme.animationFast } }

            Rectangle {
                readonly property real fraction: Math.max(0, Math.min(1, root.level))
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.margins: 4
                visible: fraction > 0
                width: Math.max(height, (surface.width - 64) * fraction)
                radius: height / 2
                color: Theme.withAlpha(String(root.muted ? Theme.danger : Theme.accent), "66")
                Behavior on width { NumberAnimation { duration: Theme.animationFast; easing.type: Easing.OutCubic } }
            }

            Icon {
                id: osdIcon
                anchors.left: parent.left
                anchors.leftMargin: Theme.spaceLg
                anchors.verticalCenter: parent.verticalCenter
                width: 20
                size: 16
                name: root.mode === "brightness" ? "brightness"
                    : root.mode === "microphone" ? (root.muted ? "micOff" : "mic")
                    : root.mode === "quiet" ? (root.muted ? "bellOff" : "bell")
                    : root.muted ? "mute" : root.level < 0.34 ? "volumeLow"
                    : root.level < 0.67 ? "volumeMid" : "volume"
            }

            Text {
                anchors.left: osdIcon.right
                anchors.leftMargin: Theme.spaceSm
                anchors.verticalCenter: parent.verticalCenter
                text: root.title + (root.muted && root.mode !== "quiet" ? " muted" : "")
                color: Theme.text
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize(12)
                font.weight: Theme.mediumWeight
            }

            Text {
                anchors.right: parent.right
                anchors.rightMargin: Theme.spaceLg
                anchors.verticalCenter: parent.verticalCenter
                text: root.mode === "quiet" ? (root.muted ? "On" : "Off") : Math.round(root.level * 100)
                color: Theme.text
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize(13)
                font.weight: Theme.strongWeight
                font.features: ({ "tnum": 1 })
            }
        }

        // A new song.
        Item {
            width: 340
            height: 62
            anchors.horizontalCenter: parent.horizontalCenter
            opacity: root.open && root.shownKind === "media" ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: Theme.animationFast } }

            ClippingRectangle {
                id: cover
                anchors.left: parent.left
                anchors.leftMargin: 9
                anchors.verticalCenter: parent.verticalCenter
                width: 44
                height: 44
                radius: 12
                color: Theme.surface

                Icon {
                    anchors.centerIn: parent
                    name: "music"
                    size: 19
                    color: Theme.accent
                }

                Image {
                    anchors.fill: parent
                    source: root.player ? root.player.trackArtUrl || "" : ""
                    sourceSize.width: 88
                    sourceSize.height: 88
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }
            }

            Column {
                anchors.left: cover.right
                anchors.leftMargin: Theme.spaceMd
                anchors.right: parent.right
                anchors.rightMargin: Theme.spaceLg
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2

                Text {
                    width: parent.width
                    elide: Text.ElideRight
                    text: root.player ? root.player.trackTitle || "" : ""
                    textFormat: Text.PlainText
                    color: Theme.text
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize(12)
                    font.weight: Theme.strongWeight
                }

                Text {
                    width: parent.width
                    elide: Text.ElideRight
                    visible: text.length > 0
                    text: root.player ? root.player.trackArtist || root.player.identity || "" : ""
                    textFormat: Text.PlainText
                    color: Theme.textMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize(10)
                    font.weight: Theme.bodyWeight
                }
            }
        }

        // A device, the charger, a drive, or a screenshot.
        Item {
            width: 330
            height: 58
            anchors.horizontalCenter: parent.horizontalCenter
            opacity: root.open && root.shownKind === "event" ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: Theme.animationFast } }

            ClippingRectangle {
                id: eventBadge
                anchors.left: parent.left
                anchors.leftMargin: 9
                anchors.verticalCenter: parent.verticalCenter
                width: root.event !== null && root.event.image ? 62 : 40
                height: 40
                radius: root.event !== null && root.event.image ? 9 : 20
                color: Theme.accentSoft

                Icon {
                    anchors.centerIn: parent
                    visible: root.event === null || !root.event.image
                    name: root.event !== null && root.event.icon ? root.event.icon : "info"
                    size: 19
                    color: Theme.accent
                }

                Image {
                    id: captureThumb
                    anchors.fill: parent
                    // The file keeps its name, so the serial is what makes it reload.
                    source: root.event !== null && root.event.image
                        ? "file://" + root.capturePath + "?" + root.captureSerial : ""
                    cache: false
                    asynchronous: true
                    sourceSize.width: 248
                    fillMode: Image.PreserveAspectCrop

                    Drag.active: captureDrag.active
                    Drag.dragType: Drag.Automatic
                    Drag.supportedActions: Qt.CopyAction
                    Drag.mimeData: ({ "text/uri-list": "file://" + root.capturePath })

                    DragHandler {
                        id: captureDrag
                        target: null
                        enabled: root.event !== null && root.event.image === true
                    }
                }
            }

            Column {
                anchors.left: eventBadge.right
                anchors.leftMargin: Theme.spaceMd
                anchors.right: eventValue.left
                anchors.rightMargin: Theme.spaceSm
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2

                Text {
                    width: parent.width
                    elide: Text.ElideRight
                    text: root.event !== null ? root.event.title : ""
                    textFormat: Text.PlainText
                    color: Theme.text
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize(12)
                    font.weight: Theme.strongWeight
                }

                Text {
                    width: parent.width
                    elide: Text.ElideRight
                    text: root.event !== null ? root.event.detail : ""
                    textFormat: Text.PlainText
                    color: Theme.textMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize(10)
                    font.weight: Theme.bodyWeight
                }
            }

            Text {
                id: eventValue
                readonly property int value: root.event !== null && root.event.value !== undefined
                    ? root.event.value : -1
                anchors.right: parent.right
                anchors.rightMargin: Theme.spaceLg
                anchors.verticalCenter: parent.verticalCenter
                text: value >= 0 ? value + "%" : ""
                color: value <= 15 ? Theme.danger : value <= 30 ? Theme.warning : Theme.text
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize(13)
                font.weight: Theme.strongWeight
                font.features: ({ "tnum": 1 })
            }
        }

        // The first unlock of the day.
        Item {
            id: greetingCard
            readonly property var weather: root.greeting !== null ? root.greeting.weather : null
            readonly property var focusDay: root.greeting !== null && root.greeting.focus
                && root.greeting.focus.sessions > 0 ? root.greeting.focus : null

            width: 420
            implicitHeight: focusDay !== null ? 132 : 92
            height: implicitHeight
            anchors.horizontalCenter: parent.horizontalCenter
            opacity: root.open && root.shownKind === "morning" ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: Theme.animationNormal } }

            Column {
                anchors.left: parent.left
                anchors.leftMargin: 24
                anchors.top: parent.top
                anchors.topMargin: 22
                spacing: 3

                Text {
                    text: root.greeting !== null ? root.greeting.greeting : ""
                    color: Theme.text
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize(20)
                    font.weight: Theme.strongWeight
                }

                Text {
                    text: Qt.formatDate(new Date(), "dddd d MMMM")
                    color: Theme.textMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize(12)
                    font.weight: Theme.bodyWeight
                }
            }

            Column {
                visible: greetingCard.weather !== null
                anchors.right: parent.right
                anchors.rightMargin: 24
                anchors.top: parent.top
                anchors.topMargin: 20
                spacing: 2

                Row {
                    anchors.right: parent.right
                    spacing: Theme.spaceSm

                    Icon {
                        anchors.verticalCenter: parent.verticalCenter
                        name: greetingCard.weather !== null ? root.weatherIcon(greetingCard.weather) : "sunny"
                        size: 22
                        color: Theme.accent
                    }

                    Text {
                        text: greetingCard.weather !== null ? greetingCard.weather.temperature + "°" : ""
                        color: Theme.text
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize(22)
                        font.weight: Theme.strongWeight
                    }
                }

                Text {
                    anchors.right: parent.right
                    text: greetingCard.weather === null ? ""
                        : greetingCard.weather.low + "° to " + greetingCard.weather.high + "°"
                            + (greetingCard.weather.rainChance >= 30
                                ? " · rain " + greetingCard.weather.rainChance + "%" : "")
                    color: Theme.textMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize(11)
                    font.weight: Theme.bodyWeight
                }
            }

            Rectangle {
                visible: greetingCard.focusDay !== null
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: 24
                y: 88
                height: 1
                color: Theme.border
            }

            Row {
                visible: greetingCard.focusDay !== null
                anchors.left: parent.left
                anchors.leftMargin: 24
                y: 100
                spacing: Theme.spaceSm

                Icon {
                    anchors.verticalCenter: parent.verticalCenter
                    name: "focus"
                    size: 14
                    color: Theme.sage
                }

                Text {
                    text: greetingCard.focusDay !== null ? root.focusSummary(greetingCard.focusDay) : ""
                    color: Theme.textMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize(11)
                    font.weight: Theme.bodyWeight
                }
            }
        }

        Loader {
            id: notificationLoader
            width: 400
            anchors.horizontalCenter: parent.horizontalCenter
            active: root.currentNotification !== null
            opacity: root.open && root.shownKind === "notification" ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.animationFast } }

            sourceComponent: NotificationCard {
                notification: root.currentNotification
                toast: true
                width: 400
                color: "transparent"
                border.width: 0
                onActionInvoked: root.hideToast()
            }
        }
    }

    // One frame at rest size first, so the glass grows out of the clock.
    Timer {
        id: openTimer
        interval: 24
        onTriggered: root.open = true
    }

    Timer {
        id: closeTimer
        interval: 280
        onTriggered: root.visible = false
    }

    Timer {
        id: osdTimer
        interval: 1500
        onTriggered: root.osdActive = false
    }

    Timer {
        id: notificationTimer
        onTriggered: root.hideToast()
    }

    Timer {
        id: eventTimer
        onTriggered: root.event = null
    }

    Timer {
        id: greetingTimer
        interval: 9000
        onTriggered: root.greeting = null
    }

    Timer {
        id: mediaTimer
        interval: 3800
        onTriggered: root.mediaActive = false
    }

    // Players publish title, artist, and cover separately; wait for all three.
    Timer {
        id: trackTimer
        interval: 450
        onTriggered: {
            if (root.track.length === 0 || root.track === root.lastTrack)
                return;
            root.lastTrack = root.track;
            if (!root.settled || !root.announces || root.fullscreen
                    || root.modeController.mode !== "cozy")
                return;
            root.mediaActive = true;
            mediaTimer.restart();
        }
    }

    // Whatever is already playing when the shell starts is not news.
    Timer {
        interval: 4000
        running: true
        onTriggered: {
            root.settled = true;
            root.requestGreeting();
        }
    }

    Timer {
        id: audioRefresh
        interval: 55
        onTriggered: {
            const node = root.pendingAudioMode === "microphone" ? root.source : root.sink;
            if (!node || !node.audio)
                return;
            root.level = Math.max(0, Math.min(1.5, node.audio.volume));
            root.muted = node.audio.muted;
            root.showOsd(root.pendingAudioMode);
        }
    }

    Process {
        id: brightnessProcess
        stdout: StdioCollector {
            onStreamFinished: {
                const match = text.match(/,(\d+(?:\.\d+)?)%,/);
                if (!match)
                    return;
                root.level = Math.max(0, Math.min(1, Number(match[1]) / 100));
                root.muted = false;
                root.showOsd("brightness");
            }
        }
    }
}
