import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import "../theme"

PanelWindow {
    id: bar

    required property var modelData
    readonly property string primaryMonitor: Quickshell.env("COZY_PRIMARY_MONITOR") || ""
    readonly property bool isPrimary: primaryMonitor !== ""
        ? modelData.name === primaryMonitor
        : modelData === Quickshell.screens[0]
    readonly property int firstWorkspace: isPrimary ? 1 : 6

    screen: modelData
    color: "transparent"
    surfaceFormat.opaque: false
    implicitHeight: Theme.barHeight + Theme.barMargin * 2
    exclusiveZone: implicitHeight

    mask: Region {
        Region {
            item: workspaceIsland
            radius: Theme.radiusMedium
        }
        Region {
            item: titleIsland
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

    WlrLayershell.namespace: "cozy-shell"

    GlassSurface {
        id: workspaceIsland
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
                onToggled: launcher.open()
            }

            Rectangle {
                width: 1
                height: 18
                color: Theme.border
                anchors.verticalCenter: parent.verticalCenter
            }

            Repeater {
                model: 5
                WorkspacePill {
                    required property int index
                    workspaceId: bar.firstWorkspace + index
                }
            }
        }
    }

    GlassSurface {
        id: titleIsland
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        height: Theme.barHeight
        width: Math.min(420, titleText.implicitWidth + Theme.spaceXl * 2)
        visible: titleText.text.length > 0

        Text {
            id: titleText
            anchors.centerIn: parent
            width: Math.min(370, implicitWidth)
            elide: Text.ElideRight
            text: Hyprland.activeToplevel ? Hyprland.activeToplevel.title : ""
            color: Theme.textMuted
            font.family: Theme.fontFamily
            font.pixelSize: 12
        }
    }

    GlassSurface {
        id: systemIsland
        anchors.right: parent.right
        anchors.rightMargin: Theme.barMargin
        anchors.verticalCenter: parent.verticalCenter
        height: Theme.barHeight
        width: systemRow.implicitWidth + Theme.spaceLg * 2

        Row {
            id: systemRow
            anchors.centerIn: parent
            spacing: Theme.spaceSm

            QuickSettingsPill {
                id: quickSettingsPill
                onToggled: {
                    audioPopover.visible = false;
                    clockPopover.visible = false;
                    notificationCenter.visible = false;
                    quickSettingsPopover.visible = !quickSettingsPopover.visible;
                }
            }

            NotificationsPill {
                id: notificationsPill
                onToggled: {
                    audioPopover.visible = false;
                    clockPopover.visible = false;
                    quickSettingsPopover.visible = false;
                    notificationCenter.visible = !notificationCenter.visible;
                }
            }

            AudioPill {
                id: audioPill
                onToggled: {
                    clockPopover.visible = false;
                    quickSettingsPopover.visible = false;
                    notificationCenter.visible = false;
                    audioPopover.visible = !audioPopover.visible;
                }
            }

            Item {
                width: 1
                height: 28

                Rectangle {
                    anchors.centerIn: parent
                    width: 1
                    height: 18
                    color: Theme.border
                }
            }

            ClockPill {
                id: clockPill
                date: clock.date
                onToggled: {
                    audioPopover.visible = false;
                    quickSettingsPopover.visible = false;
                    notificationCenter.visible = false;
                    clockPopover.visible = !clockPopover.visible;
                }
            }
        }
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    AudioPopover {
        id: audioPopover
        anchorItem: audioPill
    }

    ClockPopover {
        id: clockPopover
        anchorItem: clockPill
        currentDate: clock.date
    }

    QuickSettingsPopover {
        id: quickSettingsPopover
        anchorItem: quickSettingsPill
    }

    NotificationCenter {
        id: notificationCenter
        anchorItem: notificationsPill
        onPreviewRequested: {
            visible = false;
            notificationToast.showPreview();
        }
    }

    NotificationToast {
        id: notificationToast
        anchorItem: notificationsPill
    }

    LauncherOverlay {
        id: launcher
        targetScreen: bar.modelData
    }
}
