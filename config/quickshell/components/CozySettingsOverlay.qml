pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Shapes
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.Pipewire
import Quickshell.Wayland
import "../theme"

PanelWindow {
    id: root

    required property var targetScreen
    required property var themeController
    required property var windowRulesController
    required property var modeController
    required property var setupController
    required property var notificationController
    required property var systemController
    required property var barLayoutController
    required property var clipboardController
    required property var backupController
    required property var soundController
    required property var morningController

    property string selectedPage: "overview"
    property string query: ""
    property bool appearanceColorsRequested: false
    readonly property var audioSink: Pipewire.defaultAudioSink
    readonly property var audioSource: Pipewire.defaultAudioSource
    readonly property bool audioAvailable: audioSink !== null && audioSink.audio !== null
    readonly property bool microphoneAvailable: audioSource !== null && audioSource.audio !== null
    readonly property var outputDevices: audioOutputs()
    readonly property var wifiDevice: findWifiDevice()
    readonly property var wifiNetwork: findWifiNetwork()
    readonly property var bluetoothAdapter: Bluetooth.defaultAdapter
    readonly property int connectedBluetoothDevices: Bluetooth.devices.values.filter(function(device) { return device.connected; }).length
    readonly property var navigation: [
        { "id": "overview", "symbol": Theme.icon("home"), "title": "Overview", "subtitle": "Your Cozy desktop", "keywords": "home status" },
        { "id": "appearance", "symbol": Theme.icon("palette"), "title": "Appearance", "subtitle": "Themes and atmosphere", "keywords": "color wallpaper blur theme interface style density rounded clean soft" },
        { "id": "audio", "symbol": Theme.icon("volume"), "title": "Audio", "subtitle": "Output and microphone", "keywords": "sound volume speaker" },
        { "id": "connectivity", "symbol": Theme.icon("wifi"), "title": "Connectivity", "subtitle": "Wi-Fi and Bluetooth", "keywords": "network wireless devices" },
        { "id": "input", "symbol": Theme.icon("mouse"), "title": "Input", "subtitle": "Keyboard and pointer", "keywords": "touchpad sensitivity layout mouse" },
        { "id": "keyboard", "symbol": Theme.icon("keyboard"), "title": "Keyboard", "subtitle": "Shortcuts and bindings", "keywords": "keys shortcuts hotkeys" },
        { "id": "displays", "symbol": Theme.icon("monitor"), "title": "Displays", "subtitle": "Monitors and workspaces", "keywords": "monitor screen workspace layout" },
        { "id": "applications", "symbol": Theme.icon("apps"), "title": "Applications", "subtitle": "Default window placement", "keywords": "windows app workspace rules" },
        { "id": "power", "symbol": Theme.icon("power"), "title": "Power", "subtitle": "Idle, lock and suspend", "keywords": "battery idle lock sleep suspend" },
        { "id": "notifications", "symbol": Theme.icon("bell"), "title": "Notifications", "subtitle": "Quiet mode and history", "keywords": "alerts quiet history retention" },
        { "id": "gaming", "symbol": Theme.icon("game"), "title": "Gaming", "subtitle": "Performance and game rules", "keywords": "game tearing latency pointer performance" },
        { "id": "backup", "symbol": Theme.icon("cloud"), "title": "Backup", "subtitle": "Encrypted Backblaze protection", "keywords": "cloud restic b2 restore recovery files folders snapshots" },
        { "id": "system", "symbol": Theme.icon("info"), "title": "System", "subtitle": "Hardware and diagnostics", "keywords": "gpu nvidia doctor repair version" }
    ]
    readonly property var filteredNavigation: navigation.filter(function(item) {
        const needle = root.query.trim().toLowerCase();
        return needle.length === 0
            || (item.title + " " + item.subtitle + " " + item.keywords).toLowerCase().includes(needle);
    })
    readonly property var paletteRoles: [
        { "role": "background", "label": "Background" },
        { "role": "surface", "label": "Surface" },
        { "role": "surfaceRaised", "label": "Raised surface" },
        { "role": "surfaceHover", "label": "Hover surface" },
        { "role": "border", "label": "Borders" },
        { "role": "text", "label": "Primary text" },
        { "role": "textMuted", "label": "Muted text" },
        { "role": "accent", "label": "Accent" },
        { "role": "sage", "label": "Success" },
        { "role": "danger", "label": "Danger" },
        { "role": "warning", "label": "Warning" },
        { "role": "blue", "label": "Blue" },
        { "role": "purple", "label": "Purple" },
        { "role": "cyan", "label": "Cyan" }
    ]
    readonly property var visiblePaletteRoles: {
        const roles = root.paletteRoles.slice();
        roles.push({ "role": "barText", "label": "Floating bar text" });
        return roles;
    }
    readonly property var contrastProblems: paletteContrastProblems()

    function colorLuminance(value) {
        const match = String(value || "").match(/^#([0-9a-fA-F]{6})$/);
        if (!match)
            return 0;
        const digits = match[1];
        let channels = [0, 2, 4].map(function(offset) {
            const channel = parseInt(digits.substring(offset, offset + 2), 16) / 255;
            return channel <= 0.04045 ? channel / 12.92
                : Math.pow((channel + 0.055) / 1.055, 2.4);
        });
        return channels[0] * 0.2126 + channels[1] * 0.7152 + channels[2] * 0.0722;
    }

    function contrastRatio(first, second) {
        const light = Math.max(root.colorLuminance(first), root.colorLuminance(second));
        const dark = Math.min(root.colorLuminance(first), root.colorLuminance(second));
        return (light + 0.05) / (dark + 0.05);
    }

    function paletteContrastProblems() {
        const palette = root.themeController.activePalette || {};
        const checks = [
            { "label": "primary text on background", "first": palette.text, "second": palette.background, "minimum": 4.5 },
            { "label": "primary text on surfaces", "first": palette.text, "second": palette.surface, "minimum": 4.5 },
            { "label": "muted text on background", "first": palette.textMuted, "second": palette.background, "minimum": 3.0 },
            { "label": "selection text on accent", "first": palette.background, "second": palette.accent, "minimum": 4.5 }
        ];
        return checks.filter(function(check) {
            return root.contrastRatio(check.first, check.second) < check.minimum;
        }).map(function(check) { return check.label; });
    }

    function audioOutputs() {
        return Pipewire.nodes.values.filter(function(node) {
            return node !== null && node.audio !== null && !node.isStream
                && (node.type & PwNodeType.AudioSink) !== 0
                && node.properties["media.class"] === "Audio/Sink";
        });
    }

    function findWifiDevice() {
        const devices = Networking.devices.values;
        for (let index = 0; index < devices.length; index++)
            if (devices[index].type === DeviceType.Wifi) return devices[index];
        return null;
    }

    function findWifiNetwork() {
        if (root.wifiDevice === null) return null;
        const networks = root.wifiDevice.networks.values;
        for (let index = 0; index < networks.length; index++)
            if (networks[index].connected) return networks[index];
        return null;
    }

    function openAuxiliary(target, page) {
        root.close();
        if (page)
            Quickshell.execDetached(["qs", "ipc", "call", target, "open", page]);
        else
            Quickshell.execDetached(["qs", "ipc", "call", target, "toggle"]);
    }

    function shortcutLabel(binding) {
        const names = [];
        if (binding.modmask & 64) names.push("Super");
        if (binding.modmask & 4) names.push("Ctrl");
        if (binding.modmask & 8) names.push("Alt");
        if (binding.modmask & 1) names.push("Shift");
        names.push(binding.key);
        return names.join(" + ");
    }

    InputController { id: inputController }
    PwObjectTracker { objects: Pipewire.nodes.values }

    function open(page) {
        const requested = page || "overview";
        root.appearanceColorsRequested = requested === "colors";
        root.selectedPage = root.appearanceColorsRequested ? "appearance"
            : root.navigation.some(function(item) { return item.id === requested; })
                ? requested : "overview";
        root.query = "";
        root.themeController.refresh();
        root.windowRulesController.refresh();
        root.setupController.refresh();
        root.notificationController.refreshHistory();
        root.systemController.refresh();
        root.barLayoutController.refresh();
        root.clipboardController.refresh();
        root.backupController.refresh();
        root.visible = true;
        Qt.callLater(function() { settingsSearch.forceActiveFocus(); });
    }

    function close() {
        root.visible = false;
        root.query = "";
    }

    function pageTitle() {
        const item = root.navigation.find(function(entry) { return entry.id === root.selectedPage; });
        return item ? item.title : "Cozy Settings";
    }

    function setPowerPreset(dim, lock, dpms, suspend) {
        root.setupController.idle = Object.assign({}, root.setupController.idle, {
            "COZY_IDLE_DIM_SECONDS": String(dim),
            "COZY_IDLE_LOCK_SECONDS": String(lock),
            "COZY_IDLE_DPMS_SECONDS": String(dpms),
            "COZY_IDLE_SUSPEND_SECONDS": String(suspend)
        });
        root.setupController.save();
    }

    screen: targetScreen
    anchors { top: true; bottom: true; left: true; right: true }
    exclusiveZone: 0
    color: Theme.scrim
    visible: false
    WlrLayershell.namespace: "cozy-settings-flat"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    Shortcut { sequence: "Escape"; onActivated: root.close() }
    TapHandler {
        onTapped: function(eventPoint) {
            const point = eventPoint.position;
            if (point.x < panel.x || point.y < panel.y
                    || point.x > panel.x + panel.width || point.y > panel.y + panel.height)
                root.close();
        }
    }

    GlassSurface {
        id: panel
        anchors.centerIn: parent
        width: Math.min(1120, parent.width - 56)
        height: Math.min(780, parent.height - 80)
        radius: Theme.radiusLarge
        color: Theme.surfaceFrostedStrong
        scale: root.visible ? 1 : 0.97
        opacity: root.visible ? 1 : 0

        Behavior on scale { NumberAnimation { duration: Theme.animationNormal; easing.type: Easing.OutQuint } }
        Behavior on opacity { NumberAnimation { duration: Theme.animationFast; easing.type: Easing.OutCubic } }
        TapHandler { }

        Row {
            anchors.fill: parent

            Item {
                id: sidebar
                width: Math.min(244, panel.width * 0.27)
                height: parent.height

                Shape {
                    anchors.fill: parent

                    ShapePath {
                        fillColor: Theme.withAlpha(Theme.background, "58")
                        strokeColor: "transparent"
                        startX: panel.radius
                        startY: 0
                        PathLine { x: sidebar.width; y: 0 }
                        PathLine { x: sidebar.width; y: sidebar.height }
                        PathLine { x: panel.radius; y: sidebar.height }
                        PathQuad { x: 0; y: sidebar.height - panel.radius; controlX: 0; controlY: sidebar.height }
                        PathLine { x: 0; y: panel.radius }
                        PathQuad { x: panel.radius; y: 0; controlX: 0; controlY: 0 }
                    }
                }

                Column {
                    anchors.fill: parent
                    anchors.margins: Theme.spaceLg
                    spacing: Theme.spaceMd

                    Column {
                        width: parent.width
                        spacing: 2

                        Text {
                            text: "Cozy Settings"
                            color: Theme.text
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize(19)
                            font.weight: Theme.strongWeight
                        }

                        Text {
                            text: "Type to jump to a setting"
                            color: Theme.textMuted
                            font.family: Theme.fontFamily
                            font.weight: Theme.bodyWeight
                            font.pixelSize: Theme.fontSize(9)
                        }
                    }

                    Rectangle {
                        width: parent.width
                        height: 40
                        radius: Theme.radiusSmall
                        color: Theme.surface
                        border.width: 1
                        border.color: settingsSearch.activeFocus ? Theme.accentBorder : Theme.border

                        Text {
                            id: searchIcon
                            anchors.left: parent.left
                            anchors.leftMargin: Theme.spaceMd
                            anchors.verticalCenter: parent.verticalCenter
                            text: Theme.icon("search")
                            color: Theme.accent
                            font.pixelSize: Theme.fontSize(15)
                            font.family: Theme.iconFamily
                        }

                        TextInput {
                            id: settingsSearch
                            anchors.left: searchIcon.right
                            anchors.leftMargin: Theme.spaceSm
                            anchors.right: parent.right
                            anchors.rightMargin: Theme.spaceMd
                            anchors.verticalCenter: parent.verticalCenter
                            text: root.query
                            color: Theme.text
                            selectionColor: Theme.accent
                            selectedTextColor: Theme.background
                            font.family: Theme.fontFamily
                            font.weight: Theme.bodyWeight
                            font.pixelSize: Theme.fontSize(11)
                            onTextChanged: root.query = text
                            Keys.onEscapePressed: root.close()
                        }

                        Text {
                            anchors.left: settingsSearch.left
                            anchors.verticalCenter: parent.verticalCenter
                            visible: settingsSearch.text.length === 0
                            text: "Find a setting…"
                            color: Theme.textMuted
                            opacity: 0.62
                            font.family: Theme.fontFamily
                            font.weight: Theme.bodyWeight
                            font.pixelSize: Theme.fontSize(11)
                        }
                    }

                    Flickable {
                        width: parent.width
                        height: parent.height - 142
                        contentHeight: navColumn.implicitHeight
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds

                        Column {
                            id: navColumn
                            width: parent.width
                            spacing: Theme.spaceXs

                            Repeater {
                                model: root.filteredNavigation

                                SettingsNavItem {
                                    required property var modelData
                                    width: navColumn.width
                                    symbol: modelData.symbol
                                    title: modelData.title
                                    subtitle: modelData.subtitle
                                    selected: root.selectedPage === modelData.id
                                    onActivated: {
                                        root.selectedPage = modelData.id;
                                        root.query = "";
                                    }
                                }
                            }

                            Text {
                                width: parent.width
                                visible: root.filteredNavigation.length === 0
                                text: "No matching section"
                                color: Theme.textMuted
                                horizontalAlignment: Text.AlignHCenter
                                font.family: Theme.fontFamily
                                font.weight: Theme.bodyWeight
                                font.pixelSize: Theme.fontSize(10)
                                topPadding: Theme.spaceLg
                            }
                        }
                    }

                    Text {
                        width: parent.width
                        text: "Esc to close"
                        color: Theme.textMuted
                        opacity: 0.6
                        horizontalAlignment: Text.AlignHCenter
                        font.family: Theme.fontFamily
                        font.weight: Theme.bodyWeight
                        font.pixelSize: Theme.fontSize(8)
                    }
                }
            }

            Item {
                width: panel.width - sidebar.width
                height: parent.height

                Column {
                    anchors.fill: parent
                    anchors.margins: Theme.spaceXl
                    spacing: Theme.spaceMd

                    Item {
                        width: parent.width
                        height: 42

                        Column {
                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 2

                            Text {
                                text: root.pageTitle()
                                color: Theme.text
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSize(21)
                                font.weight: Theme.strongWeight
                            }

                            Text {
                                text: "Settings apply as soon as you choose them"
                                color: Theme.textMuted
                                font.family: Theme.fontFamily
                                font.weight: Theme.bodyWeight
                                font.pixelSize: Theme.fontSize(9)
                            }
                        }

                        Rectangle {
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            width: 32
                            height: 32
                            radius: Theme.radiusSmall
                            color: closeHover.hovered || activeFocus ? Theme.surfaceHover : "transparent"
                            border.width: activeFocus ? 2 : 0
                            border.color: Theme.accentBorder
                            activeFocusOnTab: true
                            Accessible.role: Accessible.Button
                            Accessible.name: "Close Cozy Settings"
                            Accessible.onPressAction: root.close()

                            Text {
                                anchors.centerIn: parent
                                text: Theme.icon("close")
                                color: Theme.textMuted
                                font.pixelSize: Theme.fontSize(13)
                                font.family: Theme.iconFamily
                            }

                            HoverHandler { id: closeHover }
                            TapHandler { onTapped: root.close() }
                            Keys.onPressed: function(event) {
                                if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter
                                        || event.key === Qt.Key_Space) {
                                    root.close();
                                    event.accepted = true;
                                }
                            }
                        }
                    }

                    Loader {
                        width: parent.width
                        height: parent.height - 42 - Theme.spaceMd
                        sourceComponent: root.selectedPage === "overview" ? overviewPage
                            : root.selectedPage === "appearance" ? appearancePage
                            : root.selectedPage === "audio" ? audioPage
                            : root.selectedPage === "connectivity" ? connectivityPage
                            : root.selectedPage === "input" ? inputPage
                            : root.selectedPage === "keyboard" ? keyboardPage
                            : root.selectedPage === "displays" ? displaysPage
                            : root.selectedPage === "applications" ? applicationsPage
                            : root.selectedPage === "power" ? powerPage
                            : root.selectedPage === "notifications" ? notificationsPage
                            : root.selectedPage === "gaming" ? gamingPage
                            : root.selectedPage === "backup" ? backupPage
                            : systemPage
                    }
                }
            }
        }
    }

    component PageFlickable: SettingsPage { }
    component ChoiceButton: ActionButton { }

    Component {
        id: backupPage
        BackupSettingsPage { controller: root.backupController }
    }

    Component {
        id: overviewPage
        PageFlickable {
            SettingsCard {
                width: parent.width
                title: "Welcome home"
                description: "Cozy Settings keeps slower, more detailed choices out of Quick Settings. Use the sidebar or search to find what you need."

                Row {
                    width: parent.width
                    spacing: Theme.spaceSm

                    ChoiceButton {
                        width: (parent.width - Theme.spaceSm * 2) / 3
                        label: root.themeController.activeName
                        detail: "current theme"
                        onChosen: root.selectedPage = "appearance"
                    }
                    ChoiceButton {
                        width: (parent.width - Theme.spaceSm * 2) / 3
                        label: root.modeController.mode
                        detail: "desktop mode"
                        onChosen: root.selectedPage = "gaming"
                    }
                    ChoiceButton {
                        width: (parent.width - Theme.spaceSm * 2) / 3
                        label: root.windowRulesController.rules.length + " saved"
                        detail: "app placements"
                        onChosen: root.selectedPage = "applications"
                    }
                }
            }

            SettingsCard {
                width: parent.width
                title: "At a glance"
                description: "Primary display: " + (root.setupController.primary || "automatic")
                    + "\nNotifications: " + (root.notificationController.quiet ? "Quiet" : "On")
                    + "\nGraphics: " + (root.systemController.gpu.nvidia_detected
                        ? (root.systemController.gpu.driver_loaded ? "NVIDIA ready" : "NVIDIA needs attention")
                        : "Integrated / non-NVIDIA")
            }
        }
    }

    Component {
        id: appearancePage
        PageFlickable {
            id: appearanceFlick

            Component.onCompleted: {
                if (root.appearanceColorsRequested)
                    Qt.callLater(function() {
                        appearanceFlick.contentY = Math.max(0, colorEditor.y - Theme.spaceMd);
                    });
            }
            SettingsCard {
                width: parent.width
                title: "Living desktop"
                description: "Small touches that follow what you are doing."

                SettingsToggle {
                    width: parent.width
                    title: "Music tints the desktop"
                    description: "While a song plays, the accent color drifts toward its cover"
                    checked: root.themeController.options.musicTint !== false
                    available: !root.themeController.busy
                    onToggled: function(checked) { root.themeController.setOption("musicTint", checked); }
                }
                SettingsToggle {
                    width: parent.width
                    title: "Clock on an empty desktop"
                    description: "A faint clock and date sit in the wallpaper when no window is open"
                    checked: root.themeController.options.etchedClock !== false
                    available: !root.themeController.busy
                    onToggled: function(checked) { root.themeController.setOption("etchedClock", checked); }
                }
                SettingsToggle {
                    width: parent.width
                    title: "Ambient screen before locking"
                    description: "When the screen dims from idleness, show a slow drifting clock"
                    checked: root.themeController.options.ambient !== false
                    available: !root.themeController.busy
                    onToggled: function(checked) { root.themeController.setOption("ambient", checked); }
                }
                SettingsToggle {
                    width: parent.width
                    title: "Firefox follows the palette"
                    description: root.themeController.options.firefox === true
                        ? "On · Firefox picks up new colors each time it starts"
                        : "Adds one line to Firefox's own style files; restart Firefox afterwards"
                    checked: root.themeController.options.firefox === true
                    available: !root.themeController.busy
                    onToggled: function(checked) { root.themeController.setOption("firefox", checked); }
                }
            }

            SettingsCard {
                width: parent.width
                title: "Wallpaper-derived color"
                description: "Follow the primary wallpaper automatically, or keep a manual palette."

                SettingsToggle {
                    width: parent.width
                    title: "Automatic palette"
                    description: root.themeController.mode === "automatic"
                        ? "Colors follow the primary wallpaper" : "A manual theme stays selected"
                    checked: root.themeController.mode === "automatic"
                    available: !root.themeController.busy
                    onToggled: function(checked) { root.themeController.setAutomatic(checked); }
                }
            }

            SettingsCard {
                width: parent.width
                title: "Color schemes"
                description: "The palette is shared by the shell, window borders, terminal, lock screen, and supported tools."

                Column {
                    width: parent.width
                    spacing: Theme.spaceXs

                    Repeater {
                        model: root.themeController.themes
                        ThemeRow {
                            required property var modelData
                            width: parent.width
                            themeData: modelData
                            selected: root.themeController.mode === "manual"
                                && root.themeController.selectedTheme === modelData.id
                            available: !root.themeController.busy
                            onActivated: root.themeController.setTheme(modelData.id)
                        }
                    }
                }
            }

            SettingsCard {
                id: colorEditor
                width: parent.width
                title: "Personalize colors"
                description: "Edit the active palette without changing its base scheme. Click a swatch or enter #RRGGBB; each edit can be restored independently."

                Rectangle {
                    width: parent.width
                    height: contrastColumn.implicitHeight + Theme.spaceMd * 2
                    radius: Theme.radiusSmall
                    color: root.contrastProblems.length > 0
                        ? Theme.withAlpha(Theme.warning, "18") : Theme.withAlpha(Theme.sage, "12")
                    border.width: 1
                    border.color: root.contrastProblems.length > 0
                        ? Theme.withAlpha(Theme.warning, "70") : Theme.withAlpha(Theme.sage, "55")

                    Column {
                        id: contrastColumn
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.margins: Theme.spaceMd
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 2

                        Text {
                            text: root.contrastProblems.length > 0
                                ? "△ Contrast needs attention" : "✓ Core contrast looks comfortable"
                            color: root.contrastProblems.length > 0 ? Theme.warning : Theme.sage
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize(10)
                            font.weight: Theme.strongWeight
                        }

                        Text {
                            width: parent.width
                            visible: root.contrastProblems.length > 0
                            text: root.contrastProblems.join(" · ")
                            color: Theme.textMuted
                            font.family: Theme.fontFamily
                            font.weight: Theme.bodyWeight
                            font.pixelSize: Theme.fontSize(9)
                            wrapMode: Text.Wrap
                        }
                    }
                }

                Grid {
                    width: parent.width
                    columns: 2
                    columnSpacing: Theme.spaceSm
                    rowSpacing: Theme.spaceSm

                    Repeater {
                        model: root.visiblePaletteRoles

                        PaletteColorRow {
                            required property var modelData
                            readonly property var palette: root.themeController.activePalette || ({})
                            readonly property var base: root.themeController.basePalette()
                            width: (parent.width - Theme.spaceSm) / 2
                            roleName: modelData.role
                            label: modelData.label
                            colorValue: String(palette[modelData.role]
                                || (modelData.role === "barText" ? palette.textMuted : "#000000"))
                            baseColor: String(base[modelData.role]
                                || (modelData.role === "barText" ? base.textMuted || "" : ""))
                            overridden: root.themeController.hasOverride(modelData.role)
                            available: !root.themeController.busy
                            onColorRequested: function(color) {
                                root.themeController.setOverride(modelData.role, color);
                            }
                            onResetRequested: root.themeController.clearOverride(modelData.role)
                        }
                    }
                }

                ChoiceButton {
                    width: parent.width
                    visible: Object.keys(root.themeController.overrides || {}).length > 0
                    label: "Restore base scheme"
                    detail: "Remove all " + Object.keys(root.themeController.overrides || {}).length
                        + " color edit" + (Object.keys(root.themeController.overrides || {}).length === 1 ? "" : "s")
                    available: !root.themeController.busy
                    onChosen: root.themeController.clearOverrides()
                }
            }

            SettingsCard {
                width: parent.width
                title: "Floating bar contrast"
                description: "Automatic follows the color scheme. Light text uses dark glass and dark text uses light glass."

                Column {
                    width: parent.width
                    spacing: Theme.spaceSm

                    Row {
                        width: parent.width
                        spacing: Theme.spaceSm

                        Text {
                            width: 92
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Primary"
                            color: Theme.text
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize(10)
                            font.weight: Theme.strongWeight
                        }

                        Repeater {
                            model: [
                                { "id": "auto", "label": "Automatic" },
                                { "id": "dark", "label": "Dark text" },
                                { "id": "light", "label": "Light text" }
                            ]
                            ChoiceButton {
                                required property var modelData
                                width: 118
                                label: modelData.label
                                selected: root.barLayoutController.primaryContrast === modelData.id
                                available: root.barLayoutController.loaded && !root.barLayoutController.saving
                                onChosen: root.barLayoutController.setContrast("primary", modelData.id)
                            }
                        }
                    }

                    Row {
                        width: parent.width
                        spacing: Theme.spaceSm

                        Text {
                            width: 92
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Secondary"
                            color: Theme.text
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize(10)
                            font.weight: Theme.strongWeight
                        }

                        Repeater {
                            model: [
                                { "id": "auto", "label": "Automatic" },
                                { "id": "dark", "label": "Dark text" },
                                { "id": "light", "label": "Light text" }
                            ]
                            ChoiceButton {
                                required property var modelData
                                width: 118
                                label: modelData.label
                                selected: root.barLayoutController.secondaryContrast === modelData.id
                                available: root.barLayoutController.loaded && !root.barLayoutController.saving
                                onChosen: root.barLayoutController.setContrast("secondary", modelData.id)
                            }
                        }
                    }
                }
            }

            SettingsCard {
                width: parent.width
                title: "Primary bar modules"
                description: "Choose what appears on the primary display. A single-display session uses this layout. Module order remains fixed for a calm, predictable bar."

                Grid {
                    width: parent.width
                    columns: 2
                    columnSpacing: Theme.spaceLg
                    rowSpacing: Theme.spaceXs

                    Repeater {
                        model: root.barLayoutController.modules

                        SettingsToggle {
                            required property var modelData
                            width: (parent.width - Theme.spaceLg) / 2
                            title: modelData.title
                            description: modelData.description
                            checked: root.barLayoutController.isVisible(modelData.id, "primary")
                            available: root.barLayoutController.loaded
                            onToggled: function(checked) {
                                root.barLayoutController.setVisible(modelData.id, "primary", checked);
                            }
                        }
                    }
                }
            }

            SettingsCard {
                width: parent.width
                title: "Secondary bar modules"
                description: "Keep the secondary display quieter or give it the same controls as the primary display."

                Grid {
                    width: parent.width
                    columns: 2
                    columnSpacing: Theme.spaceLg
                    rowSpacing: Theme.spaceXs

                    Repeater {
                        model: root.barLayoutController.modules

                        SettingsToggle {
                            required property var modelData
                            width: (parent.width - Theme.spaceLg) / 2
                            title: modelData.title
                            description: modelData.description
                            checked: root.barLayoutController.isVisible(modelData.id, "secondary")
                            available: root.barLayoutController.loaded
                            onToggled: function(checked) {
                                root.barLayoutController.setVisible(modelData.id, "secondary", checked);
                            }
                        }
                    }
                }

                Row {
                    width: parent.width
                    spacing: Theme.spaceSm

                    ChoiceButton {
                        label: "Restore Cozy defaults"
                        available: root.barLayoutController.loaded
                            && !root.barLayoutController.saving
                        onChosen: root.barLayoutController.reset()
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.barLayoutController.saving ? "Saving bar layout…" : ""
                        color: Theme.accent
                        font.family: Theme.fontFamily
                        font.weight: Theme.bodyWeight
                        font.pixelSize: Theme.fontSize(10)
                    }
                }

                FeedbackText {
                    width: parent.width
                    text: root.barLayoutController.error
                    tone: "warning"
                    font.pixelSize: Theme.fontSize(10)
                }
            }
        }
    }

    Component {
        id: audioPage
        PageFlickable {
            SettingsCard {
                width: parent.width
                title: "Output"
                description: root.audioAvailable ? root.audioSink.description : "No audio output is available."
                SettingsToggle {
                    width: parent.width
                    title: "Mute output"
                    description: root.audioAvailable ? Math.round(root.audioSink.audio.volume * 100) + "% volume" : "Unavailable"
                    checked: root.audioAvailable && root.audioSink.audio.muted
                    available: root.audioAvailable
                    onToggled: function(checked) { root.audioSink.audio.muted = checked; }
                }
                CozySlider {
                    width: parent.width
                    from: 0; to: 1.5
                    value: root.audioAvailable ? root.audioSink.audio.volume : 0
                    enabled: root.audioAvailable
                    onMoved: root.audioSink.audio.volume = value
                }
                Column {
                    width: parent.width
                    spacing: Theme.spaceXs
                    Repeater {
                        model: root.outputDevices
                        ChoiceButton {
                            required property var modelData
                            width: parent.width
                            label: modelData.description || modelData.name
                            selected: modelData === root.audioSink
                            onChosen: Pipewire.preferredDefaultAudioSink = modelData
                        }
                    }
                }
            }
            SettingsCard {
                width: parent.width
                title: "Microphone"
                description: root.microphoneAvailable ? root.audioSource.description : "No microphone is available."
                SettingsToggle {
                    width: parent.width
                    title: "Mute microphone"
                    description: root.microphoneAvailable ? Math.round(root.audioSource.audio.volume * 100) + "% input level" : "Unavailable"
                    checked: root.microphoneAvailable && root.audioSource.audio.muted
                    available: root.microphoneAvailable
                    onToggled: function(checked) { root.audioSource.audio.muted = checked; }
                }
                CozySlider {
                    width: parent.width
                    from: 0; to: 1
                    value: root.microphoneAvailable ? root.audioSource.audio.volume : 0
                    enabled: root.microphoneAvailable
                    onMoved: root.audioSource.audio.volume = value
                }
                ChoiceButton { label: "Open full mixer"; onChosen: root.openAuxiliary("audio", "") }
            }
        }
    }

    Component {
        id: connectivityPage
        PageFlickable {
            SettingsCard {
                width: parent.width
                title: "Wi-Fi"
                description: root.wifiNetwork !== null ? "Connected to " + root.wifiNetwork.name
                    : Networking.wifiEnabled ? "On · not connected" : "Off"
                SettingsToggle {
                    width: parent.width
                    title: "Wireless networking"
                    description: Networking.wifiHardwareEnabled ? "Use the Wi-Fi radio" : "The Wi-Fi radio is hardware-blocked"
                    checked: Networking.wifiEnabled
                    available: Networking.backend === NetworkBackendType.NetworkManager && Networking.wifiHardwareEnabled
                    onToggled: function(checked) { Networking.wifiEnabled = checked; }
                }
                ChoiceButton {
                    label: "Choose or manage networks"
                    available: root.wifiDevice !== null && Networking.wifiEnabled
                    onChosen: root.openAuxiliary("quicksettings", "wifi")
                }
            }
            SettingsCard {
                width: parent.width
                title: "Bluetooth"
                description: root.bluetoothAdapter === null ? "No Bluetooth adapter found"
                    : root.connectedBluetoothDevices + " connected device" + (root.connectedBluetoothDevices === 1 ? "" : "s")
                SettingsToggle {
                    width: parent.width
                    title: "Bluetooth radio"
                    description: root.bluetoothAdapter !== null && root.bluetoothAdapter.enabled ? "Available to paired devices" : "Off"
                    checked: root.bluetoothAdapter !== null && root.bluetoothAdapter.enabled
                    available: root.bluetoothAdapter !== null
                    onToggled: function(checked) { root.bluetoothAdapter.enabled = checked; }
                }
                ChoiceButton {
                    label: "Manage devices"
                    available: root.bluetoothAdapter !== null && root.bluetoothAdapter.enabled
                    onChosen: root.openAuxiliary("quicksettings", "bluetooth")
                }
            }
        }
    }

    Component {
        id: inputPage
        PageFlickable {
            SettingsCard {
                width: parent.width
                title: "Keyboard layout"
                description: "Machine-local XKB layout. Changes apply immediately."
                Row {
                    spacing: Theme.spaceSm
                    Repeater {
                        model: ["dk", "us", "gb", "de", "jp"]
                        ChoiceButton {
                            required property string modelData
                            label: modelData.toUpperCase()
                            selected: inputController.layout === modelData
                            available: !inputController.busy
                            onChosen: { inputController.layout = modelData; inputController.save(); }
                        }
                    }
                }
            }
            SettingsCard {
                width: parent.width
                title: "Pointer"
                description: (inputController.devices.mice || []).length + " pointer device(s) detected"
                Text { text: "Sensitivity"; color: Theme.textMuted; font.family: Theme.fontFamily; font.weight: Theme.bodyWeight; font.pixelSize: Theme.fontSize(10) }
                Row {
                    spacing: Theme.spaceSm
                    Repeater {
                        model: [{"label":"Gentle","value":-0.5},{"label":"Neutral","value":0},{"label":"Quick","value":0.5}]
                        ChoiceButton {
                            required property var modelData
                            label: modelData.label
                            selected: inputController.sensitivity === modelData.value
                            available: !inputController.busy
                            onChosen: { inputController.sensitivity = modelData.value; inputController.save(); }
                        }
                    }
                }
                SettingsToggle {
                    width: parent.width
                    title: "Mouse acceleration"
                    description: checked
                        ? "Adaptive movement: faster motion travels farther"
                        : "Flat movement: distance is independent of speed"
                    checked: inputController.mouseAcceleration
                    available: !inputController.busy
                    onToggled: function(checked) {
                        inputController.mouseAcceleration = checked;
                        inputController.save();
                    }
                }
                SettingsToggle {
                    width: parent.width
                    title: "Natural scrolling"
                    description: "Move content in the direction of your fingers"
                    checked: inputController.naturalScroll
                    available: !inputController.busy
                    onToggled: function(checked) { inputController.naturalScroll = checked; inputController.save(); }
                }
                SettingsToggle {
                    width: parent.width
                    title: "Tap to click"
                    description: "A light touch performs a primary click"
                    checked: inputController.tapToClick
                    available: !inputController.busy
                    onToggled: function(checked) { inputController.tapToClick = checked; inputController.save(); }
                }
                FeedbackText {
                    text: inputController.error
                    tone: "warning"
                    font.pixelSize: Theme.fontSize(10)
                }
            }
        }
    }

    Component {
        id: keyboardPage
        PageFlickable {
            SettingsCard {
                width: parent.width
                title: "Keyboard shortcuts"
                description: root.systemController.bindings.length + " described shortcuts are registered with Hyprland."
                ChoiceButton { label: "Open searchable drawer"; onChosen: root.openAuxiliary("keybinds", "") }
                Column {
                    width: parent.width
                    spacing: Theme.spaceXs
                    Repeater {
                        model: root.systemController.bindings.slice(0, 18)
                        Rectangle {
                            required property var modelData
                            width: parent.width
                            height: 34
                            radius: Theme.radiusSmall
                            color: Theme.withAlpha(Theme.surfaceHover, "70")
                            Text {
                                anchors.left: parent.left; anchors.leftMargin: Theme.spaceMd; anchors.verticalCenter: parent.verticalCenter
                                width: parent.width * 0.62; elide: Text.ElideRight
                                text: modelData.description; color: Theme.text; font.family: Theme.fontFamily; font.weight: Theme.bodyWeight; font.pixelSize: Theme.fontSize(10)
                            }
                            Text {
                                anchors.right: parent.right; anchors.rightMargin: Theme.spaceMd; anchors.verticalCenter: parent.verticalCenter
                                text: root.shortcutLabel(modelData); color: Theme.sage; font.family: Theme.fontFamily; font.weight: Theme.bodyWeight; font.pixelSize: Theme.fontSize(9)
                            }
                        }
                    }
                }
            }
        }
    }

    Component {
        id: displaysPage
        PageFlickable {
            SettingsCard {
                width: parent.width
                title: "Connected displays"
                description: "Choose primary and secondary displays. Previewed layouts revert automatically after 15 seconds unless you keep them."

                Column {
                    width: parent.width
                    spacing: Theme.spaceSm

                    Repeater {
                        model: root.setupController.monitors
                        Rectangle {
                            required property var modelData
                            width: parent.width
                            height: 48
                            radius: Theme.radiusMedium
                            color: Theme.withAlpha(Theme.surfaceHover, "70")

                            Text {
                                anchors.left: parent.left
                                anchors.leftMargin: Theme.spaceMd
                                anchors.verticalCenter: parent.verticalCenter
                                text: modelData.name
                                color: Theme.text
                                font.family: Theme.fontFamily
                                font.weight: Theme.bodyWeight
                                font.pixelSize: Theme.fontSize(11)
                            }
                            Text {
                                anchors.right: parent.right
                                anchors.rightMargin: Theme.spaceMd
                                anchors.verticalCenter: parent.verticalCenter
                                text: modelData.name === root.setupController.primary
                                    ? "primary · 1–" + root.setupController.primaryWorkspaceCount
                                    : modelData.name === root.setupController.secondary
                                        ? root.setupController.primaryWorkspaceCount < 10
                                            ? "secondary · " + (root.setupController.primaryWorkspaceCount + 1) + "–10"
                                            : "secondary · none allocated"
                                        : "available"
                                color: modelData.name === root.setupController.primary ? Theme.accent : Theme.textMuted
                                font.family: Theme.fontFamily
                                font.weight: Theme.bodyWeight
                                font.pixelSize: Theme.fontSize(10)
                            }
                        }
                    }
                }
            }

            SettingsCard {
                width: parent.width
                title: "Primary display"
                description: "Owns workspaces 1–" + root.setupController.primaryWorkspaceCount + "."
                Row {
                    width: parent.width
                    spacing: Theme.spaceSm
                    Repeater {
                        model: root.setupController.monitors
                        ChoiceButton {
                            required property var modelData
                            label: modelData.name
                            detail: Math.round(modelData.width) + "×" + Math.round(modelData.height)
                            selected: root.setupController.primary === modelData.name
                            available: !root.setupController.displayBusy
                            onChosen: {
                                root.setupController.primary = modelData.name;
                                root.setupController.primaryMode = "preferred";
                                if (root.setupController.secondary === modelData.name)
                                    root.setupController.secondary = "";
                            }
                        }
                    }
                }
            }

            SettingsCard {
                width: parent.width
                title: "Secondary display"
                description: root.setupController.primaryWorkspaceCount < 10
                    ? "Optional; owns workspaces " + (root.setupController.primaryWorkspaceCount + 1) + "–10."
                    : "Optional; choose a smaller primary allocation to give it workspaces."
                Row {
                    width: parent.width
                    spacing: Theme.spaceSm
                    ChoiceButton {
                        label: "None"
                        selected: root.setupController.secondary.length === 0
                        available: !root.setupController.displayBusy
                        onChosen: root.setupController.secondary = ""
                    }
                    Repeater {
                        model: root.setupController.monitors.filter(function(item) { return item.name !== root.setupController.primary; })
                        ChoiceButton {
                            required property var modelData
                            label: modelData.name
                            selected: root.setupController.secondary === modelData.name
                            available: !root.setupController.displayBusy
                            onChosen: {
                                root.setupController.secondary = modelData.name;
                                root.setupController.secondaryMode = "preferred";
                            }
                        }
                    }
                }

                Text { text: "Arrangement"; color: Theme.textMuted; font.family: Theme.fontFamily; font.weight: Theme.bodyWeight; font.pixelSize: Theme.fontSize(10) }
                Row {
                    spacing: Theme.spaceSm
                    Repeater {
                        model: ["left", "right", "above", "below"]
                        ChoiceButton {
                            required property string modelData
                            label: modelData.charAt(0).toUpperCase() + modelData.slice(1)
                            selected: root.setupController.placement === modelData
                            available: root.setupController.secondary.length > 0 && !root.setupController.displayBusy
                            onChosen: root.setupController.placement = modelData
                        }
                    }
                }

                Text { text: "Primary resolution"; color: Theme.textMuted; font.family: Theme.fontFamily; font.weight: Theme.bodyWeight; font.pixelSize: Theme.fontSize(10) }
                Flow {
                    width: parent.width
                    spacing: Theme.spaceSm
                    Repeater {
                        model: root.setupController.resolutionsFor(root.setupController.primary)
                        ChoiceButton {
                            required property string modelData
                            label: modelData.replace("x", "×")
                            selected: root.setupController.resolutionFor(root.setupController.primary,
                                root.setupController.primaryMode) === modelData
                            available: !root.setupController.displayBusy
                            onChosen: root.setupController.primaryMode = root.setupController.chooseResolution(
                                root.setupController.primary, root.setupController.primaryMode, modelData)
                        }
                    }
                }

                Text { text: "Primary refresh rate"; color: Theme.textMuted; font.family: Theme.fontFamily; font.weight: Theme.bodyWeight; font.pixelSize: Theme.fontSize(10) }
                Flow {
                    width: parent.width
                    spacing: Theme.spaceSm
                    Repeater {
                        model: root.setupController.refreshRatesFor(root.setupController.primary,
                            root.setupController.resolutionFor(root.setupController.primary,
                                root.setupController.primaryMode))
                        ChoiceButton {
                            required property var modelData
                            label: Math.round(modelData.refresh * 100) / 100 + " Hz"
                            selected: root.setupController.effectiveMode(root.setupController.primary,
                                root.setupController.primaryMode) === modelData.mode
                            available: !root.setupController.displayBusy
                            onChosen: root.setupController.primaryMode = modelData.mode
                        }
                    }
                }

                Text { text: "Primary scale"; color: Theme.textMuted; font.family: Theme.fontFamily; font.weight: Theme.bodyWeight; font.pixelSize: Theme.fontSize(10) }
                Flow {
                    width: parent.width
                    spacing: Theme.spaceSm
                    Repeater {
                        model: [1, 1.25, 1.5, 1.75, 2]
                        ChoiceButton {
                            required property real modelData
                            label: modelData + "×"
                            selected: root.setupController.primaryScale === modelData
                            available: !root.setupController.displayBusy
                            onChosen: root.setupController.primaryScale = modelData
                        }
                    }
                }

                Text { visible: root.setupController.secondary.length > 0; text: "Secondary resolution"; color: Theme.textMuted; font.family: Theme.fontFamily; font.weight: Theme.bodyWeight; font.pixelSize: Theme.fontSize(10) }
                Flow {
                    visible: root.setupController.secondary.length > 0
                    width: parent.width
                    spacing: Theme.spaceSm
                    Repeater {
                        model: root.setupController.resolutionsFor(root.setupController.secondary)
                        ChoiceButton {
                            required property string modelData
                            label: modelData.replace("x", "×")
                            selected: root.setupController.resolutionFor(root.setupController.secondary,
                                root.setupController.secondaryMode) === modelData
                            available: !root.setupController.displayBusy
                            onChosen: root.setupController.secondaryMode = root.setupController.chooseResolution(
                                root.setupController.secondary, root.setupController.secondaryMode, modelData)
                        }
                    }
                }

                Text { visible: root.setupController.secondary.length > 0; text: "Secondary refresh rate"; color: Theme.textMuted; font.family: Theme.fontFamily; font.weight: Theme.bodyWeight; font.pixelSize: Theme.fontSize(10) }
                Flow {
                    visible: root.setupController.secondary.length > 0
                    width: parent.width
                    spacing: Theme.spaceSm
                    Repeater {
                        model: root.setupController.refreshRatesFor(root.setupController.secondary,
                            root.setupController.resolutionFor(root.setupController.secondary,
                                root.setupController.secondaryMode))
                        ChoiceButton {
                            required property var modelData
                            label: Math.round(modelData.refresh * 100) / 100 + " Hz"
                            selected: root.setupController.effectiveMode(root.setupController.secondary,
                                root.setupController.secondaryMode) === modelData.mode
                            available: !root.setupController.displayBusy
                            onChosen: root.setupController.secondaryMode = modelData.mode
                        }
                    }
                }

                Text { visible: root.setupController.secondary.length > 0; text: "Secondary scale"; color: Theme.textMuted; font.family: Theme.fontFamily; font.weight: Theme.bodyWeight; font.pixelSize: Theme.fontSize(10) }
                Flow {
                    visible: root.setupController.secondary.length > 0
                    width: parent.width
                    spacing: Theme.spaceSm
                    Repeater {
                        model: [1, 1.25, 1.5, 1.75, 2]
                        ChoiceButton {
                            required property real modelData
                            label: modelData + "×"
                            selected: root.setupController.secondaryScale === modelData
                            available: !root.setupController.displayBusy
                            onChosen: root.setupController.secondaryScale = modelData
                        }
                    }
                }

                Row {
                    spacing: Theme.spaceSm
                    ChoiceButton {
                        label: root.setupController.displayBusy ? "Applying…" : "Preview layout"
                        available: !root.setupController.displayBusy && root.setupController.previewToken.length === 0
                        onChosen: root.setupController.previewDisplay()
                    }
                    ChoiceButton {
                        visible: root.setupController.previewToken.length > 0
                        label: "Keep (" + root.setupController.previewRemaining + "s)"
                        available: !root.setupController.displayBusy
                        selected: true
                        onChosen: root.setupController.keepDisplay()
                    }
                    ChoiceButton {
                        visible: root.setupController.previewToken.length > 0
                        label: "Revert"
                        available: !root.setupController.displayBusy
                        onChosen: root.setupController.revertDisplay()
                    }
                }

                FeedbackText {
                    text: root.setupController.error
                    tone: "warning"
                    font.pixelSize: Theme.fontSize(10)
                }
            }

            SettingsCard {
                width: parent.width
                title: "Workspace allocation"
                description: "Choose where the ten workspaces split. On one display, every workspace remains available by shortcut while the bar can stay compact."

                Text {
                    text: "Primary display · 1–" + root.setupController.primaryWorkspaceCount
                    color: Theme.textMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize(10)
                    font.weight: Theme.strongWeight
                }

                Grid {
                    width: parent.width
                    columns: 5
                    columnSpacing: Theme.spaceSm
                    rowSpacing: Theme.spaceSm

                    Repeater {
                        model: 10
                        ChoiceButton {
                            required property int index
                            width: (parent.width - Theme.spaceSm * 4) / 5
                            label: String(index + 1)
                            detail: index === 0 ? "workspace" : "workspaces"
                            selected: root.setupController.primaryWorkspaceCount === index + 1
                            available: !root.setupController.workspaceSaving
                            onChosen: root.setupController.saveWorkspaces(index + 1,
                                root.setupController.singleWorkspaceCount)
                        }
                    }
                }

                Text {
                    text: "Visible on the bar with one display"
                    color: Theme.textMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize(10)
                    font.weight: Theme.strongWeight
                }

                Grid {
                    width: parent.width
                    columns: 5
                    columnSpacing: Theme.spaceSm
                    rowSpacing: Theme.spaceSm

                    Repeater {
                        model: 10
                        ChoiceButton {
                            required property int index
                            width: (parent.width - Theme.spaceSm * 4) / 5
                            label: String(index + 1)
                            detail: index === 0 ? "workspace" : "workspaces"
                            selected: root.setupController.singleWorkspaceCount === index + 1
                            available: !root.setupController.workspaceSaving
                            onChosen: root.setupController.saveWorkspaces(
                                root.setupController.primaryWorkspaceCount, index + 1)
                        }
                    }
                }

                Text {
                    visible: root.setupController.workspaceSaving
                    text: "Applying workspace layout…"
                    color: Theme.accent
                    font.family: Theme.fontFamily
                    font.weight: Theme.bodyWeight
                    font.pixelSize: Theme.fontSize(10)
                }
            }

            SettingsCard {
                width: parent.width
                title: "Application placement"
                description: "Default application workspaces now live under Applications."
                ChoiceButton { label: "Open Applications"; onChosen: root.selectedPage = "applications" }
            }
        }
    }

    Component {
        id: applicationsPage
        PageFlickable {
            SettingsCard {
                width: parent.width
                title: "Focused application"
                description: (root.windowRulesController.activeWindow.title || "No active application")
                    + "\n" + (root.windowRulesController.activeWindow.class || "Focus an app before opening Cozy Settings")

                Text {
                    text: "Choose its default workspace"
                    color: Theme.textMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize(10)
                    font.weight: Theme.strongWeight
                }

                Grid {
                    width: parent.width
                    columns: 5
                    columnSpacing: Theme.spaceSm
                    rowSpacing: Theme.spaceSm

                    Repeater {
                        model: 10
                        ChoiceButton {
                            required property int index
                            width: (parent.width - Theme.spaceSm * 4) / 5
                            label: String(index + 1)
                            available: !root.windowRulesController.busy
                                && (root.windowRulesController.activeWindow.class || "").length > 0
                            onChosen: root.windowRulesController.assign(index + 1)
                        }
                    }
                }

                Row {
                    width: parent.width
                    spacing: Theme.spaceSm
                    SettingsToggle {
                        width: (parent.width - Theme.spaceSm * 2) / 3
                        title: "Follow app"
                        description: "Switch when it opens"
                        checked: root.windowRulesController.follow
                        onToggled: function(checked) { root.windowRulesController.follow = checked; }
                    }
                    SettingsToggle {
                        width: (parent.width - Theme.spaceSm * 2) / 3
                        title: "Game options"
                        description: "Latency and pointer rules"
                        checked: root.windowRulesController.game
                        onToggled: function(checked) {
                            root.windowRulesController.game = checked;
                            if (!checked)
                                root.windowRulesController.autoGame = false;
                        }
                    }
                    SettingsToggle {
                        width: (parent.width - Theme.spaceSm * 2) / 3
                        title: "Auto mode"
                        description: "While this game exists"
                        checked: root.windowRulesController.autoGame
                        available: root.windowRulesController.game
                        onToggled: function(checked) { root.windowRulesController.autoGame = checked; }
                    }
                }
            }

            SettingsCard {
                width: parent.width
                title: "Clipboard privacy"
                description: "Future clipboard changes copied while an excluded application is focused bypass history. Existing entries cannot be classified retroactively."

                SettingsToggle {
                    width: parent.width
                    title: "Sensitive-app exclusions"
                    description: root.clipboardController.privacyEnabled
                        ? "Excluded applications never reach clipboard history"
                        : "All clipboard changes may be retained"
                    checked: root.clipboardController.privacyEnabled
                    available: root.clipboardController.loaded && !root.clipboardController.saving
                    onToggled: function(checked) { root.clipboardController.setPrivacy(checked); }
                }

                Grid {
                    width: parent.width
                    columns: 2
                    columnSpacing: Theme.spaceSm
                    rowSpacing: Theme.spaceXs

                    Repeater {
                        model: root.clipboardController.excludedApps

                        Rectangle {
                            id: clipboardExclusion
                            required property string modelData
                            width: (parent.width - Theme.spaceSm) / 2
                            height: 34
                            radius: Theme.radiusSmall
                            color: Theme.withAlpha(Theme.surfaceHover, "70")

                            Text {
                                anchors.left: parent.left
                                anchors.leftMargin: Theme.spaceMd
                                anchors.right: removeExclusion.left
                                anchors.rightMargin: Theme.spaceSm
                                anchors.verticalCenter: parent.verticalCenter
                                text: clipboardExclusion.modelData
                                elide: Text.ElideMiddle
                                color: Theme.text
                                font.family: Theme.fontFamily
                                font.weight: Theme.bodyWeight
                                font.pixelSize: Theme.fontSize(9)
                            }

                            Text {
                                id: removeExclusion
                                anchors.right: parent.right
                                anchors.rightMargin: Theme.spaceMd
                                anchors.verticalCenter: parent.verticalCenter
                                text: Theme.icon("close")
                                color: exclusionRemoveHover.hovered ? Theme.danger : Theme.textMuted
                                font.pixelSize: Theme.fontSize(13)
                                font.family: Theme.iconFamily
                                HoverHandler { id: exclusionRemoveHover }
                                TapHandler {
                                    enabled: !root.clipboardController.saving
                                    onTapped: root.clipboardController.removeExclusion(clipboardExclusion.modelData)
                                }
                            }
                        }
                    }
                }

                Row {
                    width: parent.width
                    spacing: Theme.spaceSm

                    FormField {
                        id: exclusionInput
                        width: parent.width - addExclusionButton.width - Theme.spaceSm
                        height: 36
                        placeholder: "Application class, for example com.example.vault"
                        fontFamily: Theme.fontFamily
                        fontPixelSize: Theme.fontSize(10)
                        hidePlaceholderOnFocus: false
                        onAccepted: {
                            root.clipboardController.addExclusion(text);
                            text = "";
                        }
                    }

                    ChoiceButton {
                        id: addExclusionButton
                        label: "Add"
                        available: exclusionInput.text.trim().length > 0
                            && !root.clipboardController.saving
                        onChosen: {
                            root.clipboardController.addExclusion(exclusionInput.text);
                            exclusionInput.text = "";
                        }
                    }
                }

                Row {
                    width: parent.width
                    spacing: Theme.spaceSm

                    ChoiceButton {
                        label: "Exclude focused app"
                        available: !root.clipboardController.saving
                            && String(root.windowRulesController.activeWindow.class || "").length > 0
                        onChosen: root.clipboardController.addExclusion(
                            root.windowRulesController.activeWindow.class)
                    }
                    ChoiceButton {
                        label: "Restore defaults"
                        available: !root.clipboardController.saving
                        onChosen: root.clipboardController.resetExclusions()
                    }
                }

                FeedbackText {
                    width: parent.width
                    text: root.clipboardController.error
                    tone: "warning"
                    font.pixelSize: Theme.fontSize(10)
                }
            }

            SettingsCard {
                width: parent.width
                title: "Saved applications"
                description: root.windowRulesController.rules.length === 0
                    ? "No applications have a default workspace yet." : "Rules affect newly opened windows."

                Column {
                    width: parent.width
                    spacing: Theme.spaceXs
                    Repeater {
                        model: root.windowRulesController.rules
                        Rectangle {
                            id: appRule
                            required property var modelData
                            width: parent.width
                            height: 42
                            radius: Theme.radiusMedium
                            color: Theme.withAlpha(Theme.surfaceHover, "70")
                            Text {
                                anchors.left: parent.left
                                anchors.leftMargin: Theme.spaceMd
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width - 100
                                text: appRule.modelData.name + "  ·  workspace " + appRule.modelData.workspace
                                    + (appRule.modelData.game ? "  ·  game" : "")
                                color: Theme.text
                                font.family: Theme.fontFamily
                                font.weight: Theme.bodyWeight
                                font.pixelSize: Theme.fontSize(10)
                                elide: Text.ElideRight
                            }
                            Text {
                                anchors.right: parent.right
                                anchors.rightMargin: Theme.spaceMd
                                anchors.verticalCenter: parent.verticalCenter
                                text: "remove"
                                color: removeHover.hovered ? Theme.danger : Theme.textMuted
                                font.family: Theme.fontFamily
                                font.weight: Theme.bodyWeight
                                font.pixelSize: Theme.fontSize(9)
                            }
                            HoverHandler { id: removeHover }
                            TapHandler { onTapped: root.windowRulesController.remove(appRule.modelData.id) }
                        }
                    }
                }
            }
        }
    }

    Component {
        id: powerPage
        PageFlickable {
            SettingsCard {
                width: parent.width
                title: "Idle behavior"
                description: "Current: dim after " + Math.round(Number(root.setupController.idle.COZY_IDLE_DIM_SECONDS) / 60)
                    + " min · lock after " + Math.round(Number(root.setupController.idle.COZY_IDLE_LOCK_SECONDS) / 60)
                    + " min · suspend after " + Math.round(Number(root.setupController.idle.COZY_IDLE_SUSPEND_SECONDS) / 60) + " min"

                Row {
                    width: parent.width
                    spacing: Theme.spaceSm
                    ChoiceButton {
                        width: (parent.width - Theme.spaceSm * 2) / 3
                        label: "Balanced"
                        detail: "5 · 10 · 30 min"
                        available: !root.setupController.saving
                        onChosen: root.setPowerPreset(300, 600, 660, 1800)
                    }
                    ChoiceButton {
                        width: (parent.width - Theme.spaceSm * 2) / 3
                        label: "Patient"
                        detail: "10 · 20 · 60 min"
                        available: !root.setupController.saving
                        onChosen: root.setPowerPreset(600, 1200, 1260, 3600)
                    }
                    ChoiceButton {
                        width: (parent.width - Theme.spaceSm * 2) / 3
                        label: "Quick"
                        detail: "2 · 5 · 15 min"
                        available: !root.setupController.saving
                        onChosen: root.setPowerPreset(120, 300, 360, 900)
                    }
                }

                SettingsToggle {
                    width: parent.width
                    title: "Automatic suspend"
                    description: "Games and active inhibitors still prevent idle actions"
                    checked: root.setupController.idle.COZY_IDLE_SUSPEND_ENABLED === "true"
                    available: !root.setupController.saving
                    onToggled: function(checked) {
                        root.setupController.idle = Object.assign({}, root.setupController.idle, {
                            "COZY_IDLE_SUSPEND_ENABLED": checked ? "true" : "false"
                        });
                        root.setupController.save();
                    }
                }
            }
        }
    }

    Component {
        id: notificationsPage
        PageFlickable {
            SettingsCard {
                width: parent.width
                title: "Quiet mode"
                description: "Suppress ordinary interruptions. Critical notifications remain visible."
                SettingsToggle {
                    width: parent.width
                    title: "Quiet notifications"
                    description: root.notificationController.quiet ? "Only critical alerts interrupt" : "Notifications may show toasts"
                    checked: root.notificationController.quiet
                    onToggled: function(checked) { root.notificationController.setQuiet(checked); }
                }
            }

            SettingsCard {
                width: parent.width
                title: "Sounds"
                description: "Soft chimes for notifications, devices, screenshots, and the focus timer. Always silent in gaming mode."
                SettingsToggle {
                    width: parent.width
                    title: "Desktop sounds"
                    description: root.soundController.enabled ? "On · announcements stay silent in quiet mode" : "Off"
                    checked: root.soundController.enabled
                    onToggled: function(checked) { root.soundController.setEnabled(checked); }
                }

                Text {
                    text: "Loudness · " + Math.round(root.soundController.volume * 100) + "%"
                    color: Theme.textMuted
                    font.family: Theme.fontFamily
                    font.weight: Theme.bodyWeight
                    font.pixelSize: Theme.fontSize(10)
                }
                CozySlider {
                    width: parent.width
                    from: 0; to: 1
                    value: root.soundController.volume
                    enabled: root.soundController.enabled
                    onMoved: root.soundController.setVolume(value)
                }
            }

            SettingsCard {
                width: parent.width
                title: "Good morning"
                description: "A short greeting from the clock the first time you unlock each day."
                SettingsToggle {
                    width: parent.width
                    title: "Daily greeting"
                    description: root.morningController.enabled ? "Shown once a day" : "Off"
                    checked: root.morningController.enabled
                    onToggled: function(checked) { root.morningController.setEnabled(checked); }
                }

                Text {
                    width: parent.width
                    wrapMode: Text.WordWrap
                    text: root.morningController.error.length > 0 ? root.morningController.error
                        : root.morningController.place.length > 0
                            ? "Weather for " + root.morningController.place + ". Clear the field and press Enter to stop."
                            : "Type your town and press Enter to add the weather. Only the town's rough position is sent, to open-meteo.com, once a day."
                    color: root.morningController.error.length > 0 ? Theme.danger : Theme.textMuted
                    font.family: Theme.fontFamily
                    font.weight: Theme.bodyWeight
                    font.pixelSize: Theme.fontSize(10)
                }

                Row {
                    width: parent.width
                    spacing: Theme.spaceSm

                    FormField {
                        id: placeInput
                        width: parent.width - previewGreeting.width - Theme.spaceSm
                        height: 36
                        placeholder: root.morningController.place.length > 0 ? root.morningController.place : "Town"
                        fontPixelSize: Theme.fontSize(10)
                        hidePlaceholderOnFocus: false
                        onAccepted: {
                            root.morningController.setPlace(text);
                            text = "";
                        }
                    }

                    ChoiceButton {
                        id: previewGreeting
                        label: "Preview"
                        onChosen: {
                            root.close();
                            root.morningController.preview();
                        }
                    }
                }
            }

            SettingsCard {
                width: parent.width
                title: "History retention"
                description: root.notificationController.history.length + " stored · keep up to "
                    + root.notificationController.maxHistory + " for " + root.notificationController.retentionDays + " days"

                Text { text: "Maximum items"; color: Theme.textMuted; font.family: Theme.fontFamily; font.weight: Theme.bodyWeight; font.pixelSize: Theme.fontSize(10) }
                Row {
                    spacing: Theme.spaceSm
                    Repeater {
                        model: [40, 80, 160]
                        ChoiceButton {
                            required property int modelData
                            label: String(modelData)
                            selected: root.notificationController.maxHistory === modelData
                            onChosen: root.notificationController.configureHistory(modelData, root.notificationController.retentionDays)
                        }
                    }
                }

                Text { text: "Keep history"; color: Theme.textMuted; font.family: Theme.fontFamily; font.weight: Theme.bodyWeight; font.pixelSize: Theme.fontSize(10) }
                Row {
                    spacing: Theme.spaceSm
                    Repeater {
                        model: [3, 7, 30]
                        ChoiceButton {
                            required property int modelData
                            label: modelData + " days"
                            selected: root.notificationController.retentionDays === modelData
                            onChosen: root.notificationController.configureHistory(root.notificationController.maxHistory, modelData)
                        }
                    }
                }
            }
        }
    }

    Component {
        id: gamingPage
        PageFlickable {
            SettingsCard {
                width: parent.width
                title: "Gaming mode"
                description: "Reduces compositor effects, enables global tearing support, hides the primary bar, and turns on Quiet mode."
                SettingsToggle {
                    width: parent.width
                    title: "Gaming mode"
                    description: root.modeController.mode === "game" ? "Performance presentation is active" : "The Cozy presentation is active"
                    checked: root.modeController.mode === "game"
                    available: root.modeController.loaded && root.modeController.pendingMode.length === 0
                    onToggled: function(checked) { root.modeController.setMode(checked ? "game" : "cozy"); }
                }

                SettingsToggle {
                    width: parent.width
                    title: "Automatic Game mode"
                    description: !root.modeController.automaticGameAvailable
                        ? "Waiting for compositor window state"
                        : root.modeController.automaticGameEngaged
                        ? "Active for " + root.modeController.automaticGameMatches.join(", ")
                        : root.modeController.automaticGameSuppressed
                            ? "Paused until the current game closes"
                            : root.modeController.automaticGameProfiles > 0
                                ? root.modeController.automaticGameProfiles + " opt-in profile"
                                    + (root.modeController.automaticGameProfiles === 1 ? "" : "s")
                                : "No applications have opted in yet"
                    checked: root.modeController.automaticGameEnabled
                    available: root.modeController.loaded && root.modeController.automaticGameAvailable
                    onToggled: function(checked) { root.modeController.setAutomaticGameEnabled(checked); }
                }
            }

            SettingsCard {
                width: parent.width
                title: "Per-game rules"
                description: "Game options are opt-in per application. Auto mode enters the performance presentation only while that saved game exists; any manual mode change wins until it closes."
                ChoiceButton {
                    label: "Manage applications"
                    onChosen: root.selectedPage = "applications"
                }

                Column {
                    width: parent.width
                    spacing: Theme.spaceXs

                    Repeater {
                        model: root.windowRulesController.rules.filter(function(rule) { return rule.game; })

                        SettingsToggle {
                            required property var modelData
                            width: parent.width
                            title: modelData.name
                            description: "Workspace " + modelData.workspace
                                + (modelData.autoGame ? " · automatic" : " · manual only")
                            checked: modelData.autoGame === true
                            available: !root.windowRulesController.busy
                            onToggled: function(checked) {
                                root.windowRulesController.setAutoGame(modelData.id, checked);
                            }
                        }
                    }

                    EmptyState {
                        visible: root.windowRulesController.rules.filter(function(rule) { return rule.game; }).length === 0
                        text: "Mark an application with Game options first."
                        font.pixelSize: Theme.fontSize(9)
                    }
                }
            }

            SettingsCard {
                width: parent.width
                title: "Gaming readiness"
                description: "Session: " + (root.systemController.game.session || "unknown")
                    + " · kernel: " + (root.systemController.game.kernel || "unknown")
                    + "\nGameMode: " + (root.systemController.game.gamemode ? "ready" : "not installed")
                    + " · Gamescope: " + (root.systemController.game.gamescope ? "ready" : "optional")
                    + " · VRR displays: " + (root.systemController.game.vrr_monitor_count || 0)
            }
        }
    }

    Component {
        id: systemPage
        PageFlickable {
            SettingsCard {
                width: parent.width
                title: "Graphics"
                description: root.systemController.gpu.nvidia_detected
                    ? (root.systemController.gpu.driver_loaded
                        ? "NVIDIA DRM is loaded. Modeset: " + root.systemController.gpu.drm_modeset
                            + " · fbdev: " + root.systemController.gpu.drm_fbdev
                        : "NVIDIA hardware was detected, but its DRM driver is not loaded.")
                    : ((root.systemController.gpu.amd_detected ? "AMD" : root.systemController.gpu.intel_detected ? "Intel" : "Graphics")
                        + " hardware detected. NVIDIA-specific setup is not needed."
                        + "\nVulkan: " + (root.systemController.gpu.vulkan_available ? "ready" : "needs attention")
                        + " · video acceleration: " + (root.systemController.gpu.vaapi_available ? "ready" : "needs attention"))
            }

            SettingsCard {
                width: parent.width
                title: "Cozy " + root.systemController.version
                description: "Updates require a clean project tree and create a rollback snapshot before applying. Support bundles omit personal content."
            }

            SettingsCard {
                width: parent.width
                title: "Cozy Doctor"
                description: "Check managed links, dependencies, state, live shell services, and graphics status."
                ChoiceButton {
                    label: root.systemController.doctorRunning ? "Checking…" : "Run diagnostics"
                    available: !root.systemController.doctorRunning
                    onChosen: root.systemController.runDoctor()
                }

                Rectangle {
                    width: parent.width
                    height: Math.min(240, Math.max(72, doctorText.implicitHeight + Theme.spaceMd * 2))
                    visible: root.systemController.doctorOutput.length > 0
                    radius: Theme.radiusMedium
                    color: Theme.withAlpha(Theme.background, "90")
                    clip: true

                    Flickable {
                        anchors.fill: parent
                        anchors.margins: Theme.spaceMd
                        contentHeight: doctorText.implicitHeight
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded; width: 5 }

                        Text {
                            id: doctorText
                            width: parent.width - Theme.spaceSm
                            text: root.systemController.doctorOutput
                            color: root.systemController.doctorExitCode > 0 ? Theme.warning : Theme.textMuted
                            font.family: Theme.fontFamily
                            font.weight: Theme.bodyWeight
                            font.pixelSize: Theme.fontSize(8)
                            wrapMode: Text.Wrap
                        }
                    }
                }
            }
        }
    }
}
