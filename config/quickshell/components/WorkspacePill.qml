import QtQuick
import Quickshell.Hyprland
import "../theme"

Rectangle {
    id: root

    required property int workspaceId
    property color barTextColor: Theme.barText
    property var workspace: findWorkspace()
    readonly property bool active: workspace !== null && workspace.active
    readonly property bool occupied: workspace !== null && workspace.toplevels.values.length > 0

    function findWorkspace() {
        const workspaces = Hyprland.workspaces.values;
        for (let i = 0; i < workspaces.length; ++i) {
            if (workspaces[i].id === workspaceId)
                return workspaces[i];
        }
        return null;
    }

    function activate() {
        if (workspace !== null) {
            workspace.activate();
            return;
        }

        if (Hyprland.usingLua)
            Hyprland.dispatch('hl.dsp.focus({ workspace = "' + workspaceId + '" })');
        else
            Hyprland.dispatch("workspace " + workspaceId);
    }

    implicitWidth: active || occupied ? 32 : 24
    implicitHeight: active || occupied ? 28 : 24
    radius: active || occupied ? Theme.radiusSmall : Theme.radiusLarge
    color: active ? Theme.barAccent : (occupied
        ? (Theme.monochromeBar ? Theme.withAlpha(root.barTextColor, "22") : Theme.accentSoft)
        : (hover.hovered ? Theme.surfaceHover : "transparent"))
    border.width: occupied && !active ? 1 : 0
    border.color: Theme.monochromeBar ? root.barTextColor : Theme.sage

    Behavior on implicitWidth {
        NumberAnimation { duration: Theme.animationNormal; easing.type: Easing.OutCubic }
    }
    Behavior on color {
        ColorAnimation { duration: Theme.animationFast }
    }

    Text {
        anchors.centerIn: parent
        // The occupancy marker adds visual weight below the label; a tiny
        // optical nudge keeps workspace numbers centered in the pill.
        anchors.verticalCenterOffset: root.active || root.occupied ? 0 : 2
        visible: !Theme.monochromeBar || !root.active
        text: root.workspaceId
        color: root.active && !Theme.monochromeBar ? Theme.barActiveText
            : Theme.monochromeBar ? root.barTextColor : Theme.textMuted
        font.family: Theme.monoFamily
        font.pixelSize: Theme.barFontSize(11)
        font.weight: root.active ? Theme.strongWeight : Theme.mediumWeight
    }

    Rectangle {
        anchors.centerIn: parent
        visible: Theme.monochromeBar && root.active
        width: 10
        height: 10
        radius: Theme.styledRadius(2, 0)
        color: root.barTextColor
    }

    HoverHandler { id: hover }
    TapHandler { onTapped: root.activate() }
}
