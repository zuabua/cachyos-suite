import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: root

    required property var notificationController
    property string mode: "cozy"
    property bool loaded: false
    property string error: ""
    property string pendingMode: ""
    property bool automaticGameEnabled: true
    property bool automaticGameAvailable: true
    property bool automaticGameEngaged: false
    property bool automaticGameSuppressed: false
    property var automaticGameMatches: []
    property int automaticGameProfiles: 0
    readonly property string helperRoot: {
        const projectRoot = Quickshell.env("COZY_PROJECT_ROOT") || "";
        return projectRoot.length > 0
            ? projectRoot + "/bin"
            : Quickshell.env("HOME") + "/.local/bin";
    }
    readonly property string helperPath: helperRoot + "/cozy-mode"
    readonly property string gameAutoPath: helperRoot + "/cozy-game-auto"
    readonly property string statePath: {
        const configRoot = Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config";
        return configRoot + "/cozy/mode.json";
    }

    function refresh() {
        modeFile.reload();
    }

    function apply() {
        if (!applyProcess.running)
            applyProcess.exec([root.helperPath, "apply"]);
    }

    function loadMode() {
        try {
            const value = JSON.parse(modeFile.text() || "{}").mode || "";
            if (value === "cozy" || value === "focus" || value === "game") {
                const changed = root.mode !== value;
                root.mode = value;
                if (changed)
                    root.notificationController.refresh();
            }
            root.loaded = true;
            root.error = "";
        } catch (exception) {
            root.error = "Could not read desktop mode.";
        }
    }

    function setMode(requestedMode) {
        if (writeProcess.running || requestedMode === root.mode)
            return;
        root.pendingMode = requestedMode;
        root.error = "";
        writeProcess.exec([root.helperPath, "set", requestedMode]);
    }

    function toggleFocus() {
        root.setMode(root.mode === "focus" ? "cozy" : "focus");
    }

    function toggleGame() {
        root.setMode(root.mode === "game" ? "cozy" : "game");
    }

    function readAutomaticGame(text) {
        try {
            const value = JSON.parse(text || "{}");
            root.automaticGameEnabled = value.enabled !== false;
            root.automaticGameAvailable = value.available !== false;
            root.automaticGameEngaged = value.engaged === true;
            root.automaticGameSuppressed = value.suppressed === true;
            root.automaticGameMatches = value.matches || [];
            root.automaticGameProfiles = Number(value.profileCount || 0);
        } catch (exception) {
            root.error = "Could not read automatic game profiles.";
        }
    }

    function setAutomaticGameEnabled(enabled) {
        if (!autoActionProcess.running)
            autoActionProcess.exec([root.gameAutoPath, "set-enabled", enabled ? "on" : "off"]);
    }

    property FileView modeFile: FileView {
        path: root.statePath
        watchChanges: true
        preload: true
        printErrors: false
        onLoaded: root.loadMode()
        onFileChanged: reload()
        onTextChanged: root.loadMode()
    }

    Process {
        id: applyProcess
        onExited: function(exitCode) {
            if (exitCode !== 0)
                root.error = "Could not apply desktop mode.";
        }
    }

    Process {
        id: writeProcess
        stdout: StdioCollector {
            onStreamFinished: {
                const value = text.trim();
                if (value === "cozy" || value === "focus" || value === "game")
                    root.mode = value;
            }
        }
        onExited: function(exitCode) {
            if (exitCode !== 0) {
                root.error = "Could not change desktop mode.";
                root.refresh();
            }
            root.pendingMode = "";
            root.notificationController.refresh();
        }
    }

    Process {
        id: autoProcess
        stdout: StdioCollector { onStreamFinished: root.readAutomaticGame(text) }
        onExited: function(exitCode) {
            if (exitCode !== 0)
                root.error = "Could not reconcile automatic Game mode.";
        }
    }

    Process {
        id: autoActionProcess
        stdout: StdioCollector { onStreamFinished: root.readAutomaticGame(text) }
        onExited: function(exitCode) {
            if (exitCode !== 0)
                root.error = "Could not update automatic Game mode.";
        }
    }

    Timer {
        interval: 2500
        repeat: true
        running: root.loaded
        triggeredOnStart: true
        onTriggered: {
            if (!autoProcess.running && !autoActionProcess.running && !writeProcess.running)
                autoProcess.exec([root.gameAutoPath, "reconcile"]);
        }
    }

    Component.onCompleted: {
        root.apply();
    }
}
