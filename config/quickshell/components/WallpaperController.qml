import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: root

    property var selections: ({})
    property var tones: ({})
    property var images: []
    property string directory: ""
    property string error: ""
    property string notice: ""
    property bool loading: false
    readonly property string helperPath: Quickshell.env("HOME") + "/.local/bin/cozy-wallpaper"

    function selectionFor(monitorName) {
        return root.selections[monitorName] || "";
    }

    function toneFor(monitorName) {
        return root.tones[monitorName] || "unknown";
    }

    function withSelection(monitorName, imagePath) {
        const updated = {};
        Object.keys(root.selections).forEach(function(key) {
            updated[key] = root.selections[key];
        });
        if (imagePath.length > 0)
            updated[monitorName] = imagePath;
        else
            delete updated[monitorName];
        root.selections = updated;
    }

    function refreshSelections() {
        if (!selectionsProcess.running)
            selectionsProcess.exec([root.helperPath, "reconcile"]);
    }

    function refreshCatalog() {
        if (catalogProcess.running)
            return;
        root.loading = true;
        root.error = "";
        catalogProcess.exec([root.helperPath, "list"]);
    }

    function setSelection(monitorName, imagePath) {
        if (actionProcess.running)
            return;
        root.notice = "";
        root.withSelection(monitorName, imagePath);
        actionProcess.exec([root.helperPath, "set", monitorName, imagePath]);
    }

    function clearSelection(monitorName) {
        if (actionProcess.running)
            return;
        root.notice = monitorName + " is using the built-in background.";
        root.withSelection(monitorName, "");
        actionProcess.exec([root.helperPath, "clear", monitorName]);
    }

    function openDirectory() {
        if (!folderProcess.running)
            folderProcess.exec([root.helperPath, "open"]);
    }

    Process {
        id: selectionsProcess
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const result = JSON.parse(text || "{}");
                    root.selections = result.selections || {};
                    const missing = result.missing || [];
                    if (missing.length === 1)
                        root.notice = missing[0].monitor
                            + " wallpaper was removed; using the built-in background.";
                    else if (missing.length > 1)
                        root.notice = missing.length
                            + " removed wallpapers fell back to the built-in background.";
                    if (!contrastProcess.running)
                        contrastProcess.exec([root.helperPath, "contrast"]);
                } catch (exception) {
                    root.error = "Could not read saved wallpapers.";
                }
            }
        }
        onExited: function(exitCode) {
            if (exitCode !== 0)
                root.error = "Could not read saved wallpapers.";
        }
    }

    Process {
        id: contrastProcess
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.tones = JSON.parse(text || "{}"); }
                catch (exception) { root.tones = ({}); }
            }
        }
        onExited: function(exitCode) {
            if (exitCode !== 0)
                root.tones = ({});
        }
    }

    Process {
        id: catalogProcess
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const catalog = JSON.parse(text || "{}");
                    root.directory = catalog.directory || "";
                    root.images = catalog.images || [];
                } catch (exception) {
                    root.error = "Could not scan the wallpaper folder.";
                }
            }
        }
        onExited: function(exitCode) {
            root.loading = false;
            if (exitCode !== 0)
                root.error = "Could not scan the wallpaper folder.";
        }
    }

    Process {
        id: actionProcess
        onExited: function(exitCode) {
            if (exitCode !== 0) {
                root.error = "Could not save the wallpaper selection.";
                root.refreshSelections();
            } else root.refreshSelections();
        }
    }

    Process { id: folderProcess }

    Component.onCompleted: root.refreshSelections()
}
