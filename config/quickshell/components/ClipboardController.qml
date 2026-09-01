import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: root

    property bool privacyEnabled: true
    property var excludedApps: []
    property bool loaded: false
    readonly property bool saving: writeCommand.running
    property string error: ""
    readonly property string helperPath: readCommand.executable()
    readonly property string statePath: {
        const configRoot = Quickshell.env("XDG_CONFIG_HOME")
            || Quickshell.env("HOME") + "/.config";
        return configRoot + "/cozy/clipboard.json";
    }

    function readStatus(value) {
        const privacy = value.privacy || {};
        root.privacyEnabled = privacy.enabled !== false;
        root.excludedApps = Array.isArray(privacy.excluded_apps)
            ? privacy.excluded_apps.slice() : [];
        root.loaded = true;
        root.error = "";
    }

    function refresh() {
        readCommand.execute(["status"]);
    }

    function runConfiguration(argumentsValue) {
        if (writeCommand.running)
            return;
        root.error = "";
        writeCommand.execute(argumentsValue);
    }

    function setPrivacy(enabled) {
        root.privacyEnabled = enabled;
        root.runConfiguration(["privacy", enabled ? "on" : "off"]);
    }

    function addExclusion(application) {
        const value = String(application || "").trim().toLowerCase();
        if (value.length > 0)
            root.runConfiguration(["exclude", "add", value]);
    }

    function removeExclusion(application) {
        root.runConfiguration(["exclude", "remove", String(application || "")]);
    }

    function resetExclusions() {
        root.runConfiguration(["exclude", "reset"]);
    }

    HelperCommand {
        id: readCommand
        helper: "cozy-clipboard"
        failureMessage: "Could not read clipboard privacy settings."
        parseFailureMessage: failureMessage
        onSucceeded: function(value) { root.readStatus(value); }
        onFailed: function(message) { root.error = message; }
    }

    HelperCommand {
        id: writeCommand
        helper: "cozy-clipboard"
        failureMessage: "Could not save clipboard privacy settings."
        parseFailureMessage: "Clipboard settings were saved, but the response was unreadable."
        onSucceeded: function(value) { root.readStatus(value); }
        onFailed: function(message) { root.error = message; }
        onCompleted: function(exitCode) { if (exitCode !== 0) root.refresh(); }
    }

    FileView {
        path: root.statePath
        watchChanges: true
        preload: true
        printErrors: false
        onLoaded: {
            try { root.readStatus(JSON.parse(text() || "{}")); }
            catch (exception) {}
        }
        onFileChanged: reload()
        onTextChanged: {
            try { root.readStatus(JSON.parse(text() || "{}")); }
            catch (exception) {}
        }
    }

    Component.onCompleted: root.refresh()
}
