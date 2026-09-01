import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: root

    property var savedNetworks: []
    property bool available: false
    property string device: ""
    property string deviceState: "unknown"
    property string deviceReason: ""
    property string busyUuid: ""
    property string error: ""
    property string message: ""
    readonly property string helperRoot: {
        const projectRoot = Quickshell.env("COZY_PROJECT_ROOT") || "";
        return projectRoot.length > 0
            ? projectRoot + "/bin"
            : Quickshell.env("HOME") + "/.local/bin";
    }
    readonly property string helperPath: helperRoot + "/cozy-network"

    function readStatus(value) {
        const wifi = value.wifi || {};
        root.available = value.available === true;
        root.savedNetworks = Array.isArray(value.saved) ? value.saved.slice() : [];
        root.device = String(wifi.device || "");
        root.deviceState = String(wifi.state || "unknown");
        root.deviceReason = String(wifi.reason || "");
        root.error = "";
    }

    function refresh() {
        if (!statusProcess.running)
            statusProcess.exec([root.helperPath, "status"]);
    }

    function forget(uuid) {
        if (actionProcess.running || String(uuid || "").length === 0)
            return;
        root.busyUuid = String(uuid);
        root.error = "";
        root.message = "";
        actionProcess.exec([root.helperPath, "forget", root.busyUuid]);
    }

    Process {
        id: statusProcess
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.readStatus(JSON.parse(text || "{}")); }
                catch (exception) { root.error = "Saved Wi-Fi networks are unavailable."; }
            }
        }
        stderr: StdioCollector {
            onStreamFinished: {
                if (text.trim().length > 0)
                    root.error = text.trim().replace(/^cozy-network:\s*/, "");
            }
        }
        onExited: function(exitCode) {
            if (exitCode !== 0 && root.error.length === 0)
                root.error = "Saved Wi-Fi networks are unavailable.";
        }
    }

    Process {
        id: actionProcess
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const value = JSON.parse(text || "{}");
                    const forgotten = value.forgotten || {};
                    root.readStatus(value);
                    root.message = "Forgot “" + String(forgotten.name || "saved network") + "”.";
                } catch (exception) {}
            }
        }
        stderr: StdioCollector {
            onStreamFinished: {
                if (text.trim().length > 0)
                    root.error = text.trim().replace(/^cozy-network:\s*/, "");
            }
        }
        onExited: function(exitCode) {
            root.busyUuid = "";
            if (exitCode !== 0) {
                if (root.error.length === 0)
                    root.error = "Could not forget that saved Wi-Fi network.";
                root.refresh();
            }
        }
    }

    Component.onCompleted: root.refresh()
}
