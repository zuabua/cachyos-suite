import QtQuick
import Quickshell
import Quickshell.Hyprland
import "../theme"

Rectangle {
    id: root

    required property int workspaceId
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

    implicitWidth: active ? 32 : 24
    implicitHeight: 24
    radius: 12
    color: active ? Theme.accent : (hover.hovered ? Theme.surfaceHover : "transparent")
    border.width: occupied && !active ? 1 : 0
    border.color: Theme.sage

    Behavior on implicitWidth {
        NumberAnimation { duration: Theme.animationNormal; easing.type: Easing.OutCubic }
    }
    Behavior on color {
        ColorAnimation { duration: Theme.animationFast }
    }

    Text {
        anchors.centerIn: parent
        text: root.workspaceId
        color: root.active ? Theme.background : Theme.textMuted
        font.family: Theme.monoFamily
        font.pixelSize: 11
        font.weight: root.active ? Font.DemiBold : Font.Medium
    }

    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 3
        width: root.active ? 10 : 4
        height: 2
        radius: 1
        color: root.active ? Theme.background : Theme.sage
        opacity: root.active || root.occupied ? 0.9 : 0

        Behavior on width {
            NumberAnimation { duration: Theme.animationNormal; easing.type: Easing.OutCubic }
        }
        Behavior on opacity {
            NumberAnimation { duration: Theme.animationFast }
        }
    }

    HoverHandler { id: hover }
    TapHandler { onTapped: root.activate() }
}
