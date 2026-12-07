import QtQuick

Item {
    id: root

    property string mode: "manual"
    property string selectedTheme: "cozy-evening"
    property string activeId: "cozy-evening"
    property string activeName: "Cozy Evening"
    property var activePalette: ({})
    property var automaticPalette: ({})
    property var overrides: ({})
    property var options: ({})
    property var themes: []
    property bool loaded: false
    readonly property bool busy: actionCommand.running
    property string error: ""

    function refresh() {
        root.error = "";
        statusCommand.execute(["status"]);
        catalogCommand.execute(["list"]);
    }

    function setTheme(themeId) {
        root.runAction(["set", themeId]);
    }

    function setAutomatic(enabled) {
        root.runAction(["mode", enabled ? "automatic" : "manual"]);
    }

    function regenerate() {
        root.runAction(["regenerate"]);
    }

    function setOverride(role, color) {
        root.runAction(["override", role, color]);
    }

    function clearOverride(role) {
        root.runAction(["clear-override", role]);
    }

    function clearOverrides() {
        root.runAction(["clear-overrides"]);
    }

    function setOption(name, enabled) {
        const next = Object.assign({}, root.options);
        next[name] = enabled;
        root.options = next;
        root.runAction(["option", name, enabled ? "on" : "off"]);
    }

    function hasOverride(role) {
        return Object.prototype.hasOwnProperty.call(root.overrides, role);
    }

    function basePalette() {
        if (root.mode === "automatic")
            return root.automaticPalette || {};
        for (let index = 0; index < root.themes.length; ++index) {
            const theme = root.themes[index];
            if (theme.id === root.selectedTheme)
                return theme.palette || {};
        }
        return {};
    }

    function runAction(command) {
        if (actionCommand.running)
            return;
        root.error = "";
        actionCommand.execute(command);
    }

    function readActive(value) {
        if (!value)
            return;
        root.activeId = value.id || "cozy-evening";
        root.activeName = value.name || "Cozy Evening";
        root.activePalette = value.palette || {};
    }

    HelperCommand {
        id: statusCommand
        helper: "cozy-theme"
        failureMessage: "Could not read theme state."
        parseFailureMessage: failureMessage
        onSucceeded: function(status) {
            root.mode = status.state && status.state.mode || "manual";
            root.selectedTheme = status.state && status.state.selectedTheme || "cozy-evening";
            root.overrides = status.state && status.state.overrides || {};
            root.options = status.state && status.state.options || {};
            root.automaticPalette = status.state && status.state.generated
                && status.state.generated.palette || {};
            root.readActive(status.active);
            root.loaded = true;
        }
        onFailed: function(message) { root.error = message; }
    }

    HelperCommand {
        id: catalogCommand
        helper: "cozy-theme"
        emptyJson: "[]"
        failureMessage: "Could not read available themes."
        parseFailureMessage: failureMessage
        onSucceeded: function(value) { root.themes = value; }
        onFailed: function(message) { root.error = message; }
    }

    HelperCommand {
        id: actionCommand
        helper: "cozy-theme"
        failureMessage: "Could not change the theme."
        parseFailureMessage: "Theme changed, but its result could not be read."
        onSucceeded: function(value) {
            if (value.active)
                root.readActive(value.active);
            else if (value.palette)
                root.readActive(value);
        }
        onFailed: function(message) { root.error = message; }
        onCompleted: root.refresh()
    }

    Component.onCompleted: root.refresh()
}
