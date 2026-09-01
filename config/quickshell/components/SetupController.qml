import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: root

    property bool completed: true
    property bool loaded: false
    property bool saving: false
    property string error: ""
    property string primary: ""
    property string secondary: ""
    readonly property string savedPrimary: savedPrimaryValue
    readonly property string savedSecondary: savedSecondaryValue
    property string savedPrimaryValue: ""
    property string savedSecondaryValue: ""
    property var monitors: []
    property string placement: "right"
    property real primaryScale: 1
    property real secondaryScale: 1
    property int primaryWorkspaceCount: 5
    property int singleWorkspaceCount: 5
    property bool workspaceSaving: false
    property bool displayBusy: false
    property string previewToken: ""
    property int previewRemaining: 0
    property var idle: ({
        "COZY_IDLE_DIM_SECONDS": "300",
        "COZY_IDLE_LOCK_SECONDS": "600",
        "COZY_IDLE_DPMS_SECONDS": "660",
        "COZY_IDLE_SUSPEND_SECONDS": "1800",
        "COZY_IDLE_SUSPEND_ENABLED": "true"
    })

    readonly property string helperRoot: {
        const projectRoot = Quickshell.env("COZY_PROJECT_ROOT") || "";
        return projectRoot.length > 0 ? projectRoot + "/bin" : Quickshell.env("HOME") + "/.local/bin";
    }
    readonly property string helperPath: helperRoot + "/cozy-setup"
    readonly property string displayHelperPath: helperRoot + "/cozy-display"
    readonly property string ipcHelperPath: helperRoot + "/cozy-ipc"

    function refresh() {
        if (!statusProcess.running)
            statusProcess.exec([root.helperPath, "status"]);
    }

    function save() {
        if (saveProcess.running)
            return;
        const command = [
            root.helperPath, "save",
            "--primary", root.primary,
            "--secondary", root.secondary,
            "--dim", String(root.idle.COZY_IDLE_DIM_SECONDS),
            "--lock", String(root.idle.COZY_IDLE_LOCK_SECONDS),
            "--dpms", String(root.idle.COZY_IDLE_DPMS_SECONDS),
            "--suspend", String(root.idle.COZY_IDLE_SUSPEND_SECONDS),
            root.idle.COZY_IDLE_SUSPEND_ENABLED === "true"
                ? "--suspend-enabled" : "--no-suspend-enabled"
        ];
        root.saving = true;
        root.error = "";
        saveProcess.exec(command);
    }

    function saveWorkspaces(primaryCount, singleVisible) {
        if (workspaceProcess.running)
            return;
        root.workspaceSaving = true;
        root.error = "";
        workspaceProcess.exec([root.helperPath, "save-workspaces",
            "--primary-count", String(primaryCount),
            "--single-visible", String(singleVisible)]);
    }

    function dismiss() {
        if (!dismissProcess.running)
            dismissProcess.exec([root.helperPath, "dismiss"]);
    }

    function previewDisplay() {
        if (displayProcess.running || root.primary.length === 0)
            return;
        root.displayBusy = true;
        root.error = "";
        displayProcess.exec([root.displayHelperPath, "preview", "--primary", root.primary,
            "--secondary", root.secondary, "--placement", root.placement,
            "--primary-scale", String(root.primaryScale),
            "--secondary-scale", String(root.secondaryScale)]);
    }

    function keepDisplay() {
        if (!displayProcess.running && root.previewToken.length > 0) {
            root.displayBusy = true;
            displayProcess.exec([root.displayHelperPath, "confirm", root.previewToken]);
        }
    }

    function revertDisplay() {
        if (!displayProcess.running && root.previewToken.length > 0) {
            root.displayBusy = true;
            displayProcess.exec([root.displayHelperPath, "revert", root.previewToken]);
        }
    }

    function readStatus(value) {
        root.completed = value.completed !== false;
        root.primary = value.primary || "";
        root.secondary = value.secondary || "";
        root.savedPrimaryValue = value.primary || "";
        root.savedSecondaryValue = value.secondary || "";
        root.monitors = value.monitors || [];
        const display = value.display || {};
        root.primaryScale = Number(display.primaryScale || 1);
        root.secondaryScale = Number(display.secondaryScale || 1);
        const workspaces = value.workspaces || {};
        root.primaryWorkspaceCount = Number(workspaces.primaryCount || 5);
        root.singleWorkspaceCount = Number(workspaces.singleVisible || 5);
        root.idle = value.idle || root.idle;
        if (!root.primary && root.monitors.length > 0) {
            const focused = root.monitors.find(function(item) { return item.focused; });
            root.primary = focused ? focused.name : root.monitors[0].name;
        }
        root.loaded = true;
    }

    Process {
        id: statusProcess
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.readStatus(JSON.parse(text || "{}"));
                } catch (exception) {
                    root.error = "Could not read desktop setup status.";
                }
            }
        }
        onExited: function(exitCode) {
            if (exitCode !== 0)
                root.error = "Could not read desktop setup status.";
        }
    }

    Process {
        id: saveProcess
        stdout: StdioCollector {
            onStreamFinished: {
                if (text.trim().length > 0) {
                    try { root.readStatus(JSON.parse(text)); } catch (exception) {}
                }
            }
        }
        stderr: StdioCollector {
            onStreamFinished: {
                if (text.trim().length > 0)
                    root.error = text.trim().replace(/^cozy-setup:\s*/, "");
            }
        }
        onExited: function(exitCode) {
            root.saving = false;
            if (exitCode === 0) {
                root.completed = true;
                Quickshell.execDetached([root.ipcHelperPath, "reload", "--config-only"]);
            } else if (root.error.length === 0) {
                root.error = "Could not save desktop setup.";
            }
            root.refresh();
        }
    }

    Process {
        id: displayProcess
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const value = JSON.parse(text.trim() || "{}");
                    if (value.token) {
                        root.previewToken = value.token;
                        root.previewRemaining = 15;
                    } else if (value.kept || value.reverted) {
                        root.previewToken = "";
                        root.previewRemaining = 0;
                    }
                } catch (exception) {}
            }
        }
        stderr: StdioCollector {
            onStreamFinished: {
                if (text.trim().length > 0)
                    root.error = text.trim().replace(/^cozy-display:\s*/, "");
            }
        }
        onExited: function(exitCode) {
            root.displayBusy = false;
            if (exitCode !== 0 && root.error.length === 0)
                root.error = "Could not apply that display preview.";
            root.refresh();
        }
    }

    Process {
        id: workspaceProcess
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.readStatus(JSON.parse(text.trim() || "{}")); }
                catch (exception) { root.error = "Could not read workspace settings."; }
            }
        }
        stderr: StdioCollector {
            onStreamFinished: {
                if (text.trim().length > 0)
                    root.error = text.trim().replace(/^cozy-setup:\s*/, "");
            }
        }
        onExited: function(exitCode) {
            root.workspaceSaving = false;
            if (exitCode === 0)
                Quickshell.execDetached([root.ipcHelperPath, "reload", "--config-only"]);
            else if (root.error.length === 0)
                root.error = "Could not save workspace settings.";
            root.refresh();
        }
    }

    Process {
        id: dismissProcess
        onExited: function(exitCode) {
            if (exitCode === 0)
                root.completed = true;
        }
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.previewToken.length > 0
        onTriggered: {
            root.previewRemaining = Math.max(0, root.previewRemaining - 1);
            if (root.previewRemaining === 0) {
                root.previewToken = "";
                root.refresh();
            }
        }
    }

    Timer {
        interval: 8000
        repeat: true
        running: true
        onTriggered: root.refresh()
    }

    Component.onCompleted: root.refresh()
}
