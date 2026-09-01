pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import "../theme"

PanelWindow {
    id: bar

    required property var modelData
    required property var notificationService
    required property var notificationController
    required property var wallpaperController
    required property var modeController
    required property var themeController
    required property var windowRulesController
    required property var setupController
    required property var systemController
    required property var launcherController
    required property var batteryController
    required property var statusController
    required property var barLayoutController
    required property var clipboardController
    required property var inboxController
    required property var wifiController
    required property var storageController
    required property var backupController
    required property var mediaController
    required property var pomodoroController
    required property var agendaController
    readonly property string primaryMonitor: setupController.savedPrimary
        || Quickshell.env("COZY_PRIMARY_MONITOR") || ""
    readonly property string secondaryMonitor: setupController.savedSecondary
        || Quickshell.env("COZY_SECONDARY_MONITOR") || ""
    readonly property bool configuredPrimaryConnected: {
        for (let index = 0; index < Quickshell.screens.length; ++index) {
            if (Quickshell.screens[index].name === primaryMonitor)
                return true;
        }
        return false;
    }
    readonly property bool isPrimary: configuredPrimaryConnected
        ? modelData.name === primaryMonitor
        : modelData === Quickshell.screens[0]
    readonly property bool isSecondary: secondaryMonitor.length > 0
        && modelData.name === secondaryMonitor
    readonly property bool singleMonitor: Quickshell.screens.length <= 1
    readonly property string layoutTarget: isPrimary ? "primary" : "secondary"
    readonly property string contrastMode: barLayoutController.contrastFor(layoutTarget)
    readonly property string wallpaperTone: wallpaperController.toneFor(modelData.name)
    readonly property color resolvedBarText: !Theme.monochromeBar ? Theme.barText
        : contrastMode === "light" ? Theme.barLightText
        : contrastMode === "dark" ? Theme.barText
        : wallpaperTone === "dark" ? Theme.barLightText : Theme.barText
    readonly property int firstWorkspace: isPrimary ? 1 : setupController.primaryWorkspaceCount + 1
    readonly property int workspaceCount: singleMonitor
        ? setupController.singleWorkspaceCount
        : isPrimary ? setupController.primaryWorkspaceCount
        : isSecondary ? 10 - setupController.primaryWorkspaceCount : 0
    readonly property bool workspaceIslandVisible:
        (moduleVisible("launcher") && modeController.mode === "cozy")
        || (moduleVisible("workspaces") && workspaceCount > 0)
    readonly property bool systemIslandVisible:
        (moduleVisible("media") && modeController.mode === "cozy" && mediaController.available)
        || moduleVisible("quickSettings")
        || moduleVisible("notifications")
        || (moduleVisible("audio") && modeController.mode === "cozy")
        || (moduleVisible("battery") && batteryController.available)
    readonly property var activeToplevel: Hyprland.activeToplevel
    readonly property var barMonitor: Hyprland.monitorFor(modelData)
    readonly property bool ownsActiveToplevel: activeToplevel !== null
        && barMonitor !== null
        && ((activeToplevel.monitor !== null
                && activeToplevel.monitor.name === barMonitor.name)
            || (activeToplevel.workspace !== null
                && barMonitor.activeWorkspace !== null
                && activeToplevel.workspace.id === barMonitor.activeWorkspace.id
                && barMonitor.focused))
    readonly property real activeApplicationRoom: Math.max(0,
        (bar.width - clockIsland.width) / 2
            - (workspaceIsland.x + workspaceIsland.width) - Theme.spaceSm * 2)
    readonly property bool activeApplicationVisible: moduleVisible("activeApplication")
        && ownsActiveToplevel && activeApplicationPill.windowTitle.length > 0
        && activeApplicationRoom >= 112
    readonly property bool barContentVisible: workspaceIslandVisible
        || moduleVisible("clock") || systemIslandVisible || activeApplicationVisible
    readonly property int compositorTopGap: modeController.mode === "game" ? 0
        : modeController.mode === "focus" ? 4 : 8
    readonly property int windowTopInset: modeController.mode === "game"
        ? 0 : Theme.windowTopInset
    readonly property int reservedHeight: Theme.monochromeBar
        ? 0 : Theme.barHeight + Theme.barMargin * 2

    function moduleVisible(moduleId) {
        return barLayoutController.isVisible(moduleId, layoutTarget);
    }

    function showNotificationCenter() {
        notificationToast.hideToast();
        mediaPopover.visible = false;
        audioPopover.visible = false;
        clockPopover.visible = false;
        quickSettingsPopover.visible = false;
        notificationCenter.open();
    }

    function toggleNotificationCenter() {
        if (notificationCenter.visible)
            notificationCenter.close();
        else
            bar.showNotificationCenter();
    }

    screen: modelData
    visible: (bar.modeController.mode !== "game" || !bar.isPrimary)
        && bar.barContentVisible
    color: "transparent"
    surfaceFormat.opaque: false
    // Include Hyprland's top window gap in the surface so the visible islands
    // are centered in all the space above tiled windows. Only reservedHeight
    // contributes to exclusion, so this does not move the windows themselves.
    implicitHeight: Math.max(Theme.barHeight,
        reservedHeight + compositorTopGap + windowTopInset)
    // Still overlays only its glyphs. It reserves no strip, so tiled windows
    // and the wallpaper continue behind the bar exactly like the reference.
    exclusiveZone: reservedHeight
    exclusionMode: Theme.monochromeBar ? ExclusionMode.Ignore : ExclusionMode.Normal

    mask: Region {
        Region {
            item: workspaceIsland
            radius: Theme.radiusMedium
        }
        Region {
            item: activeApplicationIsland
            radius: Theme.radiusMedium
        }
        Region {
            item: clockIsland
            radius: Theme.radiusMedium
        }
        Region {
            item: systemIsland
            radius: Theme.radiusMedium
        }
    }

    anchors {
        top: true
        left: true
        right: true
    }

    // Still is a true text-on-wallpaper bar. Giving it a separate namespace
    // keeps the compositor's glass/blur rule away from the full-width layer;
    // only the actual labels and indicators remain visible.
    WlrLayershell.namespace: Theme.monochromeBar ? "cozy-shell-quiet" : "cozy-shell"

    Item {
        id: systemFallbackAnchor
        anchors.right: parent.right
        anchors.rightMargin: Theme.barMargin + Theme.spaceLg
        anchors.verticalCenter: parent.verticalCenter
        width: 1
        height: 1
    }

    GlassSurface {
        id: activeApplicationIsland
        color: Theme.barIslandSurface
        border.width: Theme.barIslandBorderWidth
        visible: bar.activeApplicationVisible
        anchors.left: workspaceIsland.right
        anchors.leftMargin: Theme.spaceSm
        anchors.verticalCenter: parent.verticalCenter
        height: Theme.barHeight
        width: Math.min(bar.activeApplicationRoom, activeApplicationPill.implicitWidth)

        ActiveApplicationPill {
            id: activeApplicationPill
            anchors.fill: parent
            toplevel: bar.activeToplevel
            maximumWidth: Math.min(320, bar.activeApplicationRoom)
            barTextColor: bar.resolvedBarText
        }
    }

    GlassSurface {
        id: workspaceIsland
        color: Theme.barIslandSurface
        border.width: Theme.barIslandBorderWidth
        visible: bar.workspaceIslandVisible
        anchors.left: parent.left
        anchors.leftMargin: Theme.barMargin
        anchors.verticalCenter: parent.verticalCenter
        height: Theme.barHeight
        width: workspaceRow.implicitWidth + Theme.spaceLg * 2

        Row {
            id: workspaceRow
            anchors.centerIn: parent
            spacing: Theme.spaceXs

            LauncherPill {
                barTextColor: bar.resolvedBarText
                visible: bar.moduleVisible("launcher") && bar.modeController.mode === "cozy"
                onToggled: launcher.open()
            }

            Rectangle {
                visible: bar.moduleVisible("launcher") && bar.moduleVisible("workspaces")
                    && bar.modeController.mode === "cozy" && bar.workspaceCount > 0
                width: 1
                height: 18
                color: Theme.border
                anchors.verticalCenter: parent.verticalCenter
            }

            Repeater {
                model: bar.workspaceCount
                WorkspacePill {
                    required property int index
                    visible: bar.moduleVisible("workspaces")
                    workspaceId: bar.firstWorkspace + index
                    barTextColor: bar.resolvedBarText
                }
            }
        }
    }

    GlassSurface {
        id: clockIsland
        color: Theme.barIslandSurface
        border.width: Theme.barIslandBorderWidth
        visible: bar.moduleVisible("clock")
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        height: Theme.barHeight
        width: clockPill.implicitWidth + Theme.spaceLg * 2

        ClockPill {
            id: clockPill
            anchors.centerIn: parent
            date: clock.date
            barTextColor: bar.resolvedBarText
            onToggled: {
                mediaPopover.visible = false;
                audioPopover.visible = false;
                quickSettingsPopover.visible = false;
                notificationCenter.visible = false;
                clockPopover.visible = !clockPopover.visible;
            }
        }
    }

    GlassSurface {
        id: systemIsland
        color: Theme.barIslandSurface
        border.width: Theme.barIslandBorderWidth
        visible: bar.systemIslandVisible
        anchors.right: parent.right
        anchors.rightMargin: Theme.barMargin
        anchors.verticalCenter: parent.verticalCenter
        height: Theme.barHeight
        width: systemRow.implicitWidth + Theme.spaceLg * 2

        Row {
            id: systemRow
            anchors.centerIn: parent
            spacing: Theme.spaceSm

            MediaPill {
                id: mediaPill
                controller: bar.mediaController
                barTextColor: bar.resolvedBarText
                visible: bar.moduleVisible("media") && bar.modeController.mode === "cozy"
                    && bar.mediaController.available
                onToggled: {
                    audioPopover.visible = false;
                    clockPopover.visible = false;
                    quickSettingsPopover.visible = false;
                    notificationCenter.visible = false;
                    mediaPopover.visible = !mediaPopover.visible;
                }
            }

            QuickSettingsPill {
                id: quickSettingsPill
                controller: bar.statusController
                barTextColor: bar.resolvedBarText
                visible: bar.moduleVisible("quickSettings")
                onToggled: {
                    mediaPopover.visible = false;
                    audioPopover.visible = false;
                    clockPopover.visible = false;
                    notificationCenter.visible = false;
                    quickSettingsPopover.visible = !quickSettingsPopover.visible;
                }
            }

            NotificationsPill {
                id: notificationsPill
                visible: bar.moduleVisible("notifications")
                unreadCount: bar.notificationController.unreadCount
                quiet: bar.notificationService.quiet
                barTextColor: bar.resolvedBarText
                onToggled: bar.toggleNotificationCenter()
            }

            AudioPill {
                id: audioPill
                visible: bar.moduleVisible("audio") && bar.modeController.mode === "cozy"
                barTextColor: bar.resolvedBarText
                onVolumeAdjusted: hardwareOsd.showVolume()
                onToggled: {
                    mediaPopover.visible = false;
                    clockPopover.visible = false;
                    quickSettingsPopover.visible = false;
                    notificationCenter.visible = false;
                    audioPopover.visible = !audioPopover.visible;
                }
            }

            BatteryPill {
                controller: bar.batteryController
                shown: bar.moduleVisible("battery")
                barTextColor: bar.resolvedBarText
            }

        }
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    AudioPopover {
        id: audioPopover
        anchorItem: audioPill.visible ? audioPill : systemFallbackAnchor
    }

    MediaPopover {
        id: mediaPopover
        anchorItem: mediaPill.visible ? mediaPill : systemFallbackAnchor
        controller: bar.mediaController
    }

    Connections {
        target: bar.modeController
        function onModeChanged() {
            if (bar.modeController.mode !== "cozy")
                mediaPopover.visible = false;
        }
    }

    ClockPopover {
        id: clockPopover
        anchorItem: clockPill
        currentDate: clock.date
        pomodoroController: bar.pomodoroController
        agendaController: bar.agendaController
    }

    QuickSettingsPopover {
        id: quickSettingsPopover
        anchorItem: quickSettingsPill.visible ? quickSettingsPill : systemFallbackAnchor
        statusController: bar.statusController
        modeController: bar.modeController
        themeController: bar.themeController
        windowRulesController: bar.windowRulesController
        wifiController: bar.wifiController
        storageController: bar.storageController
        onSettingsRequested: {
            visible = false;
            cozySettings.open("overview");
        }
    }

    NotificationCenter {
        id: notificationCenter
        anchorItem: notificationsPill.visible ? notificationsPill : systemFallbackAnchor
        notificationService: bar.notificationService
        historyController: bar.notificationController
        onQuietToggleRequested: {
            bar.notificationService.toggleQuiet();
            hardwareOsd.showQuiet(bar.notificationService.quiet);
        }
    }

    NotificationToast {
        id: notificationToast
        anchorItem: notificationsPill.visible ? notificationsPill : systemFallbackAnchor
        notificationService: bar.notificationService
        toastEnabled: bar.isPrimary
    }

    LauncherOverlay {
        id: launcher
        targetScreen: bar.modelData
        controller: bar.launcherController
    }

    ClipboardOverlay {
        id: clipboard
        targetScreen: bar.modelData
        privacyController: bar.clipboardController
    }

    InboxOverlay {
        id: inbox
        targetScreen: bar.modelData
        controller: bar.inboxController
    }

    KeybindOverlay {
        id: keybinds
        targetScreen: bar.modelData
    }

    WallpaperOverlay {
        id: wallpaperPicker
        targetScreen: bar.modelData
        controller: bar.wallpaperController
    }

    CozySettingsOverlay {
        id: cozySettings
        targetScreen: bar.modelData
        themeController: bar.themeController
        windowRulesController: bar.windowRulesController
        modeController: bar.modeController
        setupController: bar.setupController
        notificationController: bar.notificationController
        systemController: bar.systemController
        barLayoutController: bar.barLayoutController
        clipboardController: bar.clipboardController
        backupController: bar.backupController
    }

    HardwareOsd {
        id: hardwareOsd
        targetScreen: bar.modelData
    }

    IpcHandler {
        enabled: bar.isPrimary
        target: "launcher"

        function open(query: string): void {
            inbox.close();
            keybinds.close();
            cozySettings.close();
            launcher.open(query);
        }

        function toggle(): void {
            if (launcher.visible)
                launcher.close();
            else {
                inbox.close();
                keybinds.close();
                cozySettings.close();
                launcher.open();
            }
        }
    }

    IpcHandler {
        enabled: bar.isPrimary
        target: "clipboard"

        function toggle(): void {
            if (clipboard.visible)
                clipboard.close();
            else {
                inbox.close();
                launcher.close();
                keybinds.close();
                cozySettings.close();
                clipboard.open();
            }
        }
    }

    IpcHandler {
        enabled: bar.isPrimary
        target: "wallpaper"

        function toggle(): void {
            if (wallpaperPicker.visible)
                wallpaperPicker.close();
            else {
                inbox.close();
                launcher.close();
                clipboard.close();
                keybinds.close();
                cozySettings.close();
                wallpaperPicker.open();
            }
        }
    }

    IpcHandler {
        enabled: bar.isPrimary
        target: "keybinds"

        function toggle(): void {
            if (keybinds.visible)
                keybinds.close();
            else {
                inbox.close();
                launcher.close();
                clipboard.close();
                wallpaperPicker.close();
                cozySettings.close();
                keybinds.open();
            }
        }
    }

    IpcHandler {
        enabled: bar.isPrimary
        target: "inbox"

        function toggle(): void {
            if (inbox.visible) {
                inbox.close();
            } else {
                launcher.close();
                clipboard.close();
                wallpaperPicker.close();
                keybinds.close();
                cozySettings.close();
                inbox.open();
            }
        }
    }

    IpcHandler {
        enabled: bar.isPrimary
        target: "audio"

        function toggle(): void {
            inbox.close();
            cozySettings.close();
            quickSettingsPopover.visible = false;
            audioPopover.visible = !audioPopover.visible;
        }
    }

    IpcHandler {
        enabled: bar.isPrimary
        target: "quicksettings"

        function open(page: string): void {
            inbox.close();
            cozySettings.close();
            audioPopover.visible = false;
            quickSettingsPopover.visible = true;
            if (page === "wifi")
                quickSettingsPopover.openWifiPage();
            else if (page === "bluetooth")
                quickSettingsPopover.openBluetoothPage();
            else if (page === "brightness")
                quickSettingsPopover.openBrightnessPage();
            else if (page === "storage")
                quickSettingsPopover.openStoragePage();
        }

        function close(): void {
            quickSettingsPopover.visible = false;
        }
    }

    IpcHandler {
        enabled: bar.isPrimary
        target: "settings"

        function open(page: string): void {
            inbox.close();
            mediaPopover.visible = false;
            audioPopover.visible = false;
            clockPopover.visible = false;
            quickSettingsPopover.visible = false;
            notificationCenter.visible = false;
            launcher.close();
            clipboard.close();
            wallpaperPicker.close();
            keybinds.close();
            cozySettings.open(page);
        }

        function toggle(): void {
            if (cozySettings.visible)
                cozySettings.close();
            else {
                inbox.close();
                mediaPopover.visible = false;
                audioPopover.visible = false;
                clockPopover.visible = false;
                quickSettingsPopover.visible = false;
                notificationCenter.visible = false;
                launcher.close();
                clipboard.close();
                wallpaperPicker.close();
                keybinds.close();
                cozySettings.open("overview");
            }
        }
    }

    IpcHandler {
        enabled: bar.isPrimary
        target: "osd"

        function volume(): void { hardwareOsd.showVolume(); }
        function microphone(): void { hardwareOsd.showMicrophone(); }
        function brightness(): void { hardwareOsd.showBrightness(); }
    }

    IpcHandler {
        enabled: bar.isPrimary
        target: "media"

        function toggle(): void {
            if (!bar.mediaController.available)
                return;
            audioPopover.visible = false;
            clockPopover.visible = false;
            quickSettingsPopover.visible = false;
            notificationCenter.visible = false;
            mediaPopover.visible = !mediaPopover.visible;
        }

        function playPause(): void { bar.mediaController.togglePlaying(); }
        function previous(): void { bar.mediaController.previous(); }
        function next(): void { bar.mediaController.next(); }
    }

    IpcHandler {
        enabled: bar.isPrimary
        target: "notifications"

        function open(): void { bar.showNotificationCenter(); }
        function close(): void { notificationCenter.close(); }

        function toggle(): void {
            bar.notificationService.toggleQuiet();
            hardwareOsd.showQuiet(bar.notificationService.quiet);
        }
    }
}
