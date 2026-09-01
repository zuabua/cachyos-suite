import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: root

    readonly property var modules: [
        { "id": "launcher", "title": "Launcher", "description": "Application and command search" },
        { "id": "workspaces", "title": "Workspaces", "description": "Workspace navigation pills" },
        { "id": "activeApplication", "title": "Active application", "description": "Focused window title on its display" },
        { "id": "clock", "title": "Clock", "description": "Time, calendar, and focus timer" },
        { "id": "media", "title": "Media", "description": "Now-playing controls when active" },
        { "id": "quickSettings", "title": "Quick Settings", "description": "Connectivity and brightness status" },
        { "id": "notifications", "title": "Notifications", "description": "Unread state and history" },
        { "id": "audio", "title": "Audio", "description": "Output volume and mixer" },
        { "id": "battery", "title": "Battery", "description": "Charge and optional time estimate" }
    ]
    readonly property var defaultModuleIds: modules.map(function(module) { return module.id; })
    property var primaryModules: defaultModuleIds.slice()
    property var secondaryModules: defaultModuleIds.slice()
    property string primaryContrast: "auto"
    property string secondaryContrast: "auto"
    property bool loaded: false
    readonly property bool saving: writeCommand.running || contrastCommand.running
    property bool writePending: false
    property string error: ""
    readonly property string statePath: {
        const configRoot = Quickshell.env("XDG_CONFIG_HOME")
            || Quickshell.env("HOME") + "/.config";
        return configRoot + "/cozy/bar.json";
    }

    function normalize(value) {
        if (!Array.isArray(value))
            return root.defaultModuleIds.slice();
        return root.defaultModuleIds.filter(function(moduleId) {
            return value.indexOf(moduleId) >= 0;
        });
    }

    function readStatus(value) {
        root.primaryModules = root.normalize(value.primary);
        root.secondaryModules = root.normalize(value.secondary);
        root.primaryContrast = root.normalizeContrast(value.primaryContrast);
        root.secondaryContrast = root.normalizeContrast(value.secondaryContrast);
        root.loaded = true;
        root.error = "";
    }

    function normalizeContrast(value) {
        const mode = String(value || "auto");
        return ["auto", "dark", "light"].indexOf(mode) >= 0 ? mode : "auto";
    }

    function contrastFor(target) {
        return target === "secondary" ? root.secondaryContrast : root.primaryContrast;
    }

    function setContrast(target, mode) {
        const normalized = root.normalizeContrast(mode);
        if (target === "secondary")
            root.secondaryContrast = normalized;
        else
            root.primaryContrast = normalized;
        contrastCommand.execute(["contrast", target, normalized]);
    }

    function refresh() {
        readCommand.execute(["status"]);
    }

    function isVisible(moduleId, target) {
        const selected = target === "secondary"
            ? root.secondaryModules : root.primaryModules;
        return selected.indexOf(moduleId) >= 0;
    }

    function setVisible(moduleId, target, visible) {
        if (root.defaultModuleIds.indexOf(moduleId) < 0)
            return;
        const current = target === "secondary"
            ? root.secondaryModules.slice() : root.primaryModules.slice();
        const index = current.indexOf(moduleId);
        if (visible && index < 0)
            current.push(moduleId);
        else if (!visible && index >= 0)
            current.splice(index, 1);
        const normalized = root.normalize(current);
        if (target === "secondary")
            root.secondaryModules = normalized;
        else
            root.primaryModules = normalized;
        root.writePending = true;
        persistTimer.restart();
    }

    function reset() {
        root.primaryModules = root.defaultModuleIds.slice();
        root.secondaryModules = root.defaultModuleIds.slice();
        root.writePending = true;
        persistTimer.restart();
    }

    function persist() {
        if (writeCommand.running) {
            root.writePending = true;
            return;
        }
        root.writePending = false;
        root.error = "";
        writeCommand.execute([
            "replace",
            "--primary", root.primaryModules.join(","),
            "--secondary", root.secondaryModules.join(",")
        ]);
    }

    HelperCommand {
        id: readCommand
        helper: "cozy-bar"
        failureMessage: "Could not read bar layout."
        parseFailureMessage: failureMessage
        onSucceeded: function(value) { root.readStatus(value); }
        onFailed: function(message) { root.error = message; }
    }

    HelperCommand {
        id: contrastCommand
        helper: "cozy-bar"
        failureMessage: "Could not save bar contrast."
        onSucceeded: function(value) { root.readStatus(value); }
        onFailed: function(message) {
            root.error = message;
            root.refresh();
        }
    }

    HelperCommand {
        id: writeCommand
        helper: "cozy-bar"
        parseJson: false
        failureMessage: "Could not save bar layout."
        onFailed: function(message) { root.error = message; }
        onCompleted: function(exitCode) {
            if (root.writePending)
                persistTimer.restart();
            else if (exitCode !== 0)
                root.refresh();
        }
    }

    FileView {
        id: stateFile
        path: root.statePath
        watchChanges: true
        preload: true
        printErrors: false
        onLoaded: {
            try { root.readStatus(JSON.parse(text() || "{}")); }
            catch (exception) { root.error = "Could not read bar layout."; }
        }
        onFileChanged: reload()
        onTextChanged: {
            try { root.readStatus(JSON.parse(text() || "{}")); }
            catch (exception) {}
        }
    }

    Timer {
        id: persistTimer
        interval: 160
        onTriggered: root.persist()
    }

    Component.onCompleted: root.refresh()
}
