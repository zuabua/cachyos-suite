import QtQuick

Item {
    id: root

    property var rules: []
    property var activeWindow: ({})
    readonly property bool busy: actionCommand.running
    property bool game: false
    property bool autoGame: false
    property bool follow: false
    property string error: ""
    function refresh() {
        statusCommand.execute(["status"]);
    }

    function assign(workspace) {
        if (actionCommand.running)
            return;
        root.error = "";
        const command = ["assign-active", String(workspace)];
        if (root.game)
            command.push("--game");
        if (root.game && root.autoGame)
            command.push("--auto-game");
        if (root.follow)
            command.push("--follow");
        actionCommand.execute(command);
    }

    function remove(ruleId) {
        if (actionCommand.running)
            return;
        root.error = "";
        actionCommand.execute(["remove", ruleId]);
    }

    function setAutoGame(ruleId, enabled) {
        if (actionCommand.running)
            return;
        root.error = "";
        actionCommand.execute(["set-auto-game", ruleId, enabled ? "on" : "off"]);
    }

    function readStatus(value) {
        root.activeWindow = value.active || {};
        root.rules = value.rules || [];
    }

    HelperCommand {
        id: statusCommand
        helper: "cozy-window-rules"
        failureMessage: "Could not read window placement settings."
        parseFailureMessage: failureMessage
        onSucceeded: function(value) { root.readStatus(value); }
        onFailed: function(message) { root.error = message; }
    }

    HelperCommand {
        id: actionCommand
        helper: "cozy-window-rules"
        failureMessage: "Could not update window placement."
        parseFailureMessage: "Window placement changed, but its result could not be read."
        onSucceeded: function(value) { root.readStatus(value); }
        onFailed: function(message) { root.error = message; }
        onCompleted: root.refresh()
    }

    Component.onCompleted: root.refresh()
}
