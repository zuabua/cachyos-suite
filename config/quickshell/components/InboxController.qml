import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: root

    property var captures: []
    property int total: 0
    property string error: ""
    property string message: ""
    property string pendingContent: ""
    property string pendingKind: "auto"
    property bool busy: listProcess.running || addProcess.running || actionProcess.running
    readonly property string helperRoot: {
        const projectRoot = Quickshell.env("COZY_PROJECT_ROOT") || "";
        return projectRoot.length > 0 ? projectRoot + "/bin" : Quickshell.env("HOME") + "/.local/bin";
    }
    readonly property string helperPath: helperRoot + "/cozy-inbox"

    signal saved()

    function read(value) {
        root.captures = Array.isArray(value.captures) ? value.captures.slice() : root.captures;
        root.total = Number(value.total || 0);
    }

    function refresh() {
        if (!root.busy)
            listProcess.exec([root.helperPath, "list", "--limit", "80"]);
    }

    function save(content, kind) {
        if (root.busy || String(content || "").trim().length === 0)
            return;
        root.error = "";
        root.message = "";
        root.pendingContent = String(content);
        root.pendingKind = String(kind || "auto");
        addProcess.exec([root.helperPath, "add", "--kind", root.pendingKind]);
    }

    function remove(captureId) {
        if (root.busy)
            return;
        root.error = "";
        root.message = "";
        actionProcess.exec([root.helperPath, "delete", String(captureId)]);
    }

    function clear() {
        if (root.busy)
            return;
        root.error = "";
        root.message = "";
        actionProcess.exec([root.helperPath, "clear"]);
    }

    Process {
        id: listProcess
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.read(JSON.parse(text || "{}")); }
                catch (exception) { root.error = "The inbox could not be read."; }
            }
        }
        stderr: StdioCollector {
            onStreamFinished: {
                const value = text.trim().replace(/^cozy-inbox:\s*/, "");
                if (value.length > 0) root.error = value;
            }
        }
        onExited: function(exitCode) {
            if (exitCode !== 0 && root.error.length === 0)
                root.error = "The inbox could not be read.";
        }
    }

    Process {
        id: addProcess
        stdinEnabled: true
        onStarted: {
            write(root.pendingContent);
            root.pendingContent = "";
        }
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const value = JSON.parse(text || "{}");
                    if (value.saved === true) {
                        root.message = "Captured to Inbox.";
                        root.saved();
                    }
                } catch (exception) { root.error = "The capture response was unreadable."; }
            }
        }
        stderr: StdioCollector {
            onStreamFinished: {
                const value = text.trim().replace(/^cozy-inbox:\s*/, "");
                if (value.length > 0) root.error = value;
            }
        }
        onExited: function(exitCode) {
            if (exitCode !== 0 && root.error.length === 0)
                root.error = "The capture could not be saved.";
            root.refresh();
        }
    }

    Process {
        id: actionProcess
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const value = JSON.parse(text || "{}");
                    root.read(value);
                    root.message = value.cleared !== undefined ? "Inbox cleared." : "Capture removed.";
                } catch (exception) { root.error = "The inbox response was unreadable."; }
            }
        }
        stderr: StdioCollector {
            onStreamFinished: {
                const value = text.trim().replace(/^cozy-inbox:\s*/, "");
                if (value.length > 0) root.error = value;
            }
        }
        onExited: function(exitCode) {
            if (exitCode !== 0 && root.error.length === 0)
                root.error = "The inbox action failed.";
        }
    }
}
