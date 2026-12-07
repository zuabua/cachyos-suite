import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets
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

    // Distinct application icons on this workspace, so the bar answers
    // "where did I leave that?" without visiting each one.
    readonly property var icons: {
        const found = [];
        if (workspace === null)
            return found;
        const windows = workspace.toplevels.values;
        for (let i = 0; i < windows.length && found.length < 3; ++i) {
            const appId = windows[i].wayland ? String(windows[i].wayland.appId || "") : "";
            const entry = appId.length > 0 ? DesktopEntries.heuristicLookup(appId) : null;
            const path = Quickshell.iconPath(entry && entry.icon ? entry.icon : appId, true);
            if (path.length > 0 && found.indexOf(path) < 0)
                found.push(path);
        }
        return found;
    }

    implicitWidth: Math.max(26, content.implicitWidth + 16)
    implicitHeight: 26
    radius: 9
    color: !active && hover.hovered ? Theme.surfaceHover : "transparent"

    Behavior on color {
        ColorAnimation { duration: Theme.animationFast }
    }

    Accessible.role: Accessible.Button
    Accessible.name: "Workspace " + workspaceId
    Accessible.onPressAction: root.activate()

    Row {
        id: content
        anchors.centerIn: parent
        spacing: 6

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.workspaceId
            color: root.active ? Theme.background : root.barTextColor
            opacity: root.active || root.occupied ? 1 : 0.42
            font.family: Theme.fontFamily
            font.pixelSize: Theme.barFontSize(11)
            font.weight: root.active ? Theme.headingWeight : Theme.mediumWeight
        }

        Repeater {
            model: root.icons

            IconImage {
                required property string modelData
                anchors.verticalCenter: parent.verticalCenter
                implicitSize: 16
                source: modelData
                opacity: root.active ? 1 : 0.75
            }
        }
    }

    HoverHandler { id: hover }
    TapHandler { onTapped: root.activate() }
}
