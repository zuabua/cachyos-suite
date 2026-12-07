import QtQuick

// Asks cozy-morning for the day's greeting. The helper answers "show" once a day.
Item {
    id: root

    property bool enabled: true
    property string place: ""
    property string error: ""
    readonly property bool busy: settingsCommand.running

    signal greet(var greeting)

    function check() { checkCommand.execute(["check"]); }
    function preview() { checkCommand.execute(["check", "--force"]); }
    function setEnabled(value) { settingsCommand.execute(["enable", value ? "on" : "off"]); }
    function setPlace(name) {
        const wanted = String(name || "").trim();
        settingsCommand.execute(["place", wanted.length > 0 ? wanted : "off"]);
    }

    function applyStatus(value) {
        root.enabled = value.enabled !== false;
        root.place = String(value.place || "");
        root.error = "";
    }

    HelperCommand {
        id: checkCommand
        helper: "cozy-morning"
        onSucceeded: function(value) {
            if (value.show === true)
                root.greet(value);
        }
    }

    HelperCommand {
        id: settingsCommand
        helper: "cozy-morning"
        failureMessage: "Could not save the greeting settings."
        onSucceeded: function(value) { root.applyStatus(value); }
        onFailed: function(message) { root.error = message; }
    }

    Component.onCompleted: settingsCommand.execute(["status"])
}
