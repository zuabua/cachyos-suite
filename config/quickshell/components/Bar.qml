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
    implicitHeight: Theme.barHeight + Theme.barMargin * 2
    exclusiveZone: implicitHeight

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
        width: workspaceRow.implicitWidth + Theme.spaceMd * 2

        Row {
            id: workspaceRow
            anchors.centerIn: parent
            spacing: Theme.spaceXs

            Repeater {
                model: 5
                WorkspacePill { workspaceId: bar.firstWorkspace + index }
            }
        }
    }

    GlassSurface {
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
        anchors.right: parent.right
        anchors.rightMargin: Theme.barMargin
        anchors.verticalCenter: parent.verticalCenter
        height: Theme.barHeight
        width: systemRow.implicitWidth + Theme.spaceMd * 2

        Row {
            id: systemRow
            anchors.centerIn: parent
            spacing: Theme.spaceSm

            AudioPill {
                id: audioPill
                onToggled: audioPopover.visible = !audioPopover.visible
            }

            Rectangle {
                width: 1
                height: 18
                color: Theme.border
                anchors.verticalCenter: parent.verticalCenter
            }

            Text {
                text: Qt.formatDateTime(clock.date, "ddd  HH:mm")
                color: Theme.text
                font.family: Theme.fontFamily
                font.pixelSize: 13
                font.weight: Font.DemiBold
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
}

