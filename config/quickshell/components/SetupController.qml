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
    property string primaryMode: "preferred"
    property string secondaryMode: "preferred"
    property real primaryScale: 1
    property real secondaryScale: 1
    property int primaryWorkspaceCount: 5
    property int singleWorkspaceCount: 5
    property bool workspaceSaving: false
    property bool displayBusy: false
    property bool forceDisplayRead: false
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
            "--primary-mode", root.primaryMode,
            "--secondary-mode", root.secondaryMode,
            "--primary-scale", String(root.primaryScale),
            "--secondary-scale", String(root.secondaryScale)]);
    }

    function monitorFor(name) {
        return root.monitors.find(function(item) { return item.name === name; });
    }

    function parsedMode(mode) {
        const match = /^(\d+)x(\d+)@(\d+(?:\.\d+)?)(?:Hz)?$/.exec(String(mode || ""));
        return match ? { "mode": String(mode), "width": Number(match[1]),
            "height": Number(match[2]), "refresh": Number(match[3]) } : null;
    }

    function modesFor(name) {
        const monitor = root.monitorFor(name);
        if (!monitor || !Array.isArray(monitor.availableModes))
            return [];
        return monitor.availableModes.map(root.parsedMode).filter(function(item) { return item !== null; });
    }

    function effectiveMode(name, configured) {
        const modes = root.modesFor(name);
        if (configured !== "preferred" && modes.some(function(item) { return item.mode === configured; }))
            return configured;
        const monitor = root.monitorFor(name);
        if (!monitor || modes.length === 0)
            return configured;
        let closest = modes[0];
        let closestDistance = Number.MAX_VALUE;
        modes.forEach(function(item) {
            const distance = Math.abs(item.width - Number(monitor.width || 0))
                + Math.abs(item.height - Number(monitor.height || 0))
                + Math.abs(item.refresh - Number(monitor.refreshRate || 0));
            if (distance < closestDistance) {
                closest = item;
                closestDistance = distance;
            }
        });
        return closest.mode;
    }

    function resolutionsFor(name) {
        const seen = {};
        const values = [];
        root.modesFor(name).forEach(function(item) {
            const key = item.width + "x" + item.height;
            if (!seen[key]) {
                seen[key] = true;
                values.push(key);
            }
        });
        return values;
    }

    function resolutionFor(name, configured) {
        const parsed = root.parsedMode(root.effectiveMode(name, configured));
        return parsed ? parsed.width + "x" + parsed.height : "";
    }

    function refreshRatesFor(name, resolution) {
        return root.modesFor(name).filter(function(item) {
            return item.width + "x" + item.height === resolution;
        });
    }

    function chooseResolution(name, configured, resolution) {
        const current = root.parsedMode(root.effectiveMode(name, configured));
        const choices = root.refreshRatesFor(name, resolution);
        if (choices.length === 0)
            return configured;
        let best = choices[0];
        choices.forEach(function(item) {
            if (current && Math.abs(item.refresh - current.refresh) < Math.abs(best.refresh - current.refresh))
                best = item;
            else if (!current && item.refresh > best.refresh)
                best = item;
        });
        return best.mode;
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
        root.savedPrimaryValue = value.primary || "";
        root.savedSecondaryValue = value.secondary || "";
        root.monitors = value.monitors || [];
        const display = value.display || {};
        if (!root.loaded || root.forceDisplayRead) {
            root.primary = value.primary || "";
            root.secondary = value.secondary || "";
            root.primaryMode = display.primaryMode || "preferred";
            root.secondaryMode = display.secondaryMode || "preferred";
            root.primaryScale = Number(display.primaryScale || 1);
            root.secondaryScale = Number(display.secondaryScale || 1);
            root.forceDisplayRead = false;
        }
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
            root.forceDisplayRead = true;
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
