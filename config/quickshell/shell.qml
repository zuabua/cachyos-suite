//@ pragma ShellId cozy-desktop

pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import "components"

ShellRoot {
    WallpaperController {
        id: wallpaperController
    }

    NotificationController {
        id: notificationController
    }

    ModeController {
        id: modeController
        notificationController: notificationController
    }

    MediaController {
        id: mediaController
    }

    PomodoroController {
        id: pomodoroController
    }

    AgendaController {
        id: agendaController
    }

    // One controller keeps every monitor's selector on the same global palette.
    ThemeController {
        id: themeController
    }

    WindowRulesController {
        id: windowRulesController
    }

    SystemController {
        id: systemController
    }

    LauncherController {
        id: launcherController
    }

    BatteryController {
        id: batteryController
    }

    StatusController {
        id: statusController
    }

    BarLayoutController {
        id: barLayoutController
    }

    ClipboardController {
        id: clipboardController
    }

    InboxController {
        id: inboxController
    }

    WifiController {
        id: wifiController
    }

    StorageController {
        id: storageController
    }

    BackupController {
        id: backupController
    }

    SetupController {
        id: setupController
    }

    NotificationServer {
        id: notificationService

        property bool quiet: notificationController.quiet

        function toggleQuiet(): void {
            notificationController.toggle();
        }

        keepOnReload: true
        persistenceSupported: true
        bodySupported: true
        bodyMarkupSupported: false
        bodyHyperlinksSupported: false
        bodyImagesSupported: true
        actionsSupported: true
        actionIconsSupported: false
        imageSupported: true
        inlineReplySupported: false

        onNotification: function(notification) {
            notificationController.capture(notification);
        }
    }

    Variants {
        model: Quickshell.screens

        Wallpaper { controller: wallpaperController }
    }

    Variants {
        model: Quickshell.screens

        Bar {
            notificationService: notificationService
            notificationController: notificationController
            wallpaperController: wallpaperController
            modeController: modeController
            themeController: themeController
            windowRulesController: windowRulesController
            setupController: setupController
            systemController: systemController
            launcherController: launcherController
            batteryController: batteryController
            statusController: statusController
            barLayoutController: barLayoutController
            clipboardController: clipboardController
            inboxController: inboxController
            wifiController: wifiController
            storageController: storageController
            backupController: backupController
            mediaController: mediaController
            pomodoroController: pomodoroController
            agendaController: agendaController
        }
    }

    Variants {
        model: Quickshell.screens

        Item {
            id: screenDelegate
            required property var modelData

            OnboardingOverlay {
                screenData: screenDelegate.modelData
                controller: setupController
            }
        }
    }
}
