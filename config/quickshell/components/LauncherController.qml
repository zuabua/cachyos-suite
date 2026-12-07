import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: root

    property var applications: ({})
    property var pendingRecords: []
    property var recentFiles: []
    property var scenes: []
    property var calculation: ({ "valid": false })
    property string calculationRequest: ""
    property string error: ""
    readonly property string helperRoot: {
        const projectRoot = Quickshell.env("COZY_PROJECT_ROOT") || "";
        return projectRoot.length > 0
            ? projectRoot + "/bin"
            : Quickshell.env("HOME") + "/.local/bin";
    }
    readonly property string helperPath: helperRoot + "/cozy-launcher"
    readonly property string sceneHelperPath: helperRoot + "/cozy-scene"

    function refresh() {
        if (!statusProcess.running)
            statusProcess.exec([root.helperPath, "status"]);
        if (!recentProcess.running)
            recentProcess.exec([root.helperPath, "recent"]);
        if (!sceneProcess.running)
            sceneProcess.exec([root.sceneHelperPath, "list"]);
    }

    function calculate(expression) {
        root.calculationRequest = expression;
        root.calculation = ({ "valid": false });
        root.flushCalculation();
    }

    function flushCalculation() {
        if (calculateProcess.running || root.calculationRequest.length === 0)
            return;
        const expression = root.calculationRequest;
        root.calculationRequest = "";
        calculateProcess.exec([root.helperPath, "calculate", expression]);
    }

    function deleteScene(sceneId) {
        if (!sceneDeleteProcess.running)
            sceneDeleteProcess.exec([root.sceneHelperPath, "delete", sceneId]);
    }

    function usage(applicationId) {
        return root.applications[applicationId] || ({ "count": 0, "last_used": 0 });
    }

    function record(applicationId) {
        const current = root.usage(applicationId);
        const updated = Object.assign({}, root.applications);
        updated[applicationId] = {
            "count": Number(current.count || 0) + 1,
            "last_used": Math.floor(Date.now() / 1000)
        };
        root.applications = updated;
        root.pendingRecords = root.pendingRecords.concat([applicationId]);
        root.flushRecords();
    }

    function flushRecords() {
        if (recordProcess.running || root.pendingRecords.length === 0)
            return;
        const nextId = root.pendingRecords[0];
        root.pendingRecords = root.pendingRecords.slice(1);
        recordProcess.exec([root.helperPath, "record", nextId]);
    }

    function readState(text) {
        try {
            const value = JSON.parse(text || "{}");
            root.applications = value.applications || {};
            root.error = "";
        } catch (exception) {
            root.error = "Launcher history could not be read.";
        }
    }

    Process {
        id: statusProcess
        stdout: StdioCollector { onStreamFinished: root.readState(text) }
        onExited: function(exitCode) {
            if (exitCode !== 0)
                root.error = "Launcher history is unavailable.";
        }
    }

    Process {
        id: recentProcess
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.recentFiles = JSON.parse(text || "{}").files || []; }
                catch (exception) { root.recentFiles = []; }
            }
        }
    }

    Process {
        id: sceneProcess
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.scenes = JSON.parse(text || "{}").scenes || []; }
                catch (exception) { root.scenes = []; }
            }
        }
    }

    Process {
        id: sceneDeleteProcess
        onExited: sceneProcess.exec([root.sceneHelperPath, "list"])
    }

    Process {
        id: calculateProcess
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.calculation = JSON.parse(text || "{}"); }
                catch (exception) { root.calculation = ({ "valid": false }); }
            }
        }
        onExited: root.flushCalculation()
    }

    Process {
        id: recordProcess
        stdout: StdioCollector { onStreamFinished: root.readState(text) }
        onExited: function(exitCode) {
            if (exitCode !== 0)
                root.error = "This launch could not be added to launcher history.";
            root.flushRecords();
        }
    }

    Component.onCompleted: root.refresh()
}
