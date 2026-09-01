import QtQuick

Item {
    id: root

    property var gpu: ({})
    property var game: ({})
    property string version: "unknown"
    property var bindings: []
    property string doctorOutput: ""
    readonly property bool doctorRunning: doctorCommand.running
    property int doctorExitCode: -1
    property string error: ""
    function refresh() {
        gpuCommand.execute(["status", "--json"]);
        gameCommand.execute(["status", "--json"]);
        versionCommand.execute(["version"]);
        bindingsCommand.execute(["hypr", "binds"]);
    }

    function runDoctor() {
        if (doctorCommand.running)
            return;
        root.doctorOutput = "Checking the desktop…";
        root.doctorExitCode = -1;
        doctorCommand.execute(["doctor"]);
    }

    HelperCommand {
        id: gpuCommand
        helper: "cozy-gpu"
        failureMessage: "Could not read graphics status."
        parseFailureMessage: failureMessage
        onSucceeded: function(value) { root.gpu = value; root.error = ""; }
        onFailed: function(message) { root.error = message; }
    }

    HelperCommand {
        id: gameCommand
        helper: "cozy-game-check"
        failureMessage: "Could not read gaming status."
        parseFailureMessage: failureMessage
        onSucceeded: function(value) { root.game = value; }
        onFailed: function(message) { root.error = message; }
    }

    HelperCommand {
        id: versionCommand
        helper: "cozy"
        parseJson: false
        failureMessage: "Could not read the Cozy version."
        onSucceeded: function(value) { root.version = value || "unknown"; }
    }

    HelperCommand {
        id: bindingsCommand
        helper: "cozy-ipc"
        emptyJson: "[]"
        failureMessage: "Could not read registered keybinds."
        parseFailureMessage: failureMessage
        onSucceeded: function(value) {
            root.bindings = value.filter(function(binding) {
                return binding.has_description && String(binding.description || "").trim().length > 0;
            }).map(function(binding) {
                return { "description": String(binding.description).trim(),
                    "key": String(binding.key || "").toUpperCase(),
                    "modmask": Number(binding.modmask || 0) };
            });
        }
        onFailed: root.bindings = []
    }

    HelperCommand {
        id: doctorCommand
        helper: "cozy"
        parseJson: false
        failureMessage: "Doctor could not complete."
        onSucceeded: function(value) {
            root.doctorOutput = value;
            root.doctorExitCode = 0;
        }
        onFailed: function(message, exitCode, output) {
            root.doctorOutput = [output, message].filter(function(value) {
                return String(value || "").trim().length > 0;
            }).join("\n");
            root.doctorExitCode = exitCode;
        }
    }

    Component.onCompleted: root.refresh()
}
