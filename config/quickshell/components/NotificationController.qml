import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

Item {
    id: root

    property bool quiet: false
    // How many screen shares are running; notifications hide while any is.
    property int shares: 0
    property bool sharing: false
    onSharesChanged: {
        if (shares === 0) {
            shareSettle.stop();
            sharing = false;
        } else if (!sharing) {
            shareSettle.restart();
        }
    }

    // A screenshot also announces itself as a capture, for an instant.
    Timer {
        id: shareSettle
        interval: 2000
        onTriggered: root.sharing = root.shares > 0
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "screencast")
                root.shares = Math.max(0, root.shares + (event.data.split(",")[0] === "1" ? 1 : -1));
        }
    }
    property bool savedQuiet: false
    property bool loaded: false
    property bool historyLoaded: false
    property bool historyWritePending: false
    property string historyWritePayload: ""
    property var history: []
    property string error: ""
    property int maxHistory: 80
    property int retentionDays: 7
    readonly property int unreadCount: history.reduce(function(total, item) {
        return total + (item.unread ? 1 : 0);
    }, 0)
    readonly property string helperRoot: {
        const projectRoot = Quickshell.env("COZY_PROJECT_ROOT") || "";
        return projectRoot.length > 0
            ? projectRoot + "/bin"
            : Quickshell.env("HOME") + "/.local/bin";
    }
    readonly property string helperPath: helperRoot + "/cozy-notifications"

    function refresh() {
        if (!readProcess.running)
            readProcess.exec([root.helperPath, "get"]);
    }

    function refreshHistory() {
        if (!historyReadProcess.running)
            historyReadProcess.exec([root.helperPath, "history", "get"]);
    }

    function setQuiet(enabled) {
        root.quiet = enabled;
        root.error = "";
        root.persistQuiet();
    }

    function persistQuiet() {
        if (writeProcess.running)
            return;
        root.savedQuiet = root.quiet;
        writeProcess.exec([root.helperPath, "set", root.savedQuiet ? "on" : "off"]);
    }

    function toggle() {
        root.setQuiet(!root.quiet);
    }

    function clipped(value, maximum) {
        return String(value || "").slice(0, maximum);
    }

    function shouldPersist(notification) {
        const hints = notification.hints || {};
        return !notification.transient
            && hints["x-cozy-private"] !== true
            && hints["x-cozy-private"] !== 1;
    }

    function capture(notification) {
        notification.tracked = true;
        const liveId = Number(notification.id);
        const actions = notification.actions ? notification.actions.slice() : [];
        const item = {
            "key": "notification-" + liveId + "-" + Date.now(),
            "liveId": liveId,
            "appName": root.clipped(notification.appName || "Notification", 160),
            "desktopEntry": root.clipped(notification.desktopEntry, 240),
            "summary": root.clipped(notification.summary, 500),
            "body": root.clipped(notification.body, 4000),
            "image": root.clipped(notification.image || notification.appIcon, 1000),
            "urgency": Number(notification.urgency),
            "timestamp": Date.now(),
            "unread": true,
            "actions": actions,
            "actionsExpired": false,
            "liveNotification": notification,
            "persistable": root.shouldPersist(notification),
            "restored": false
        };
        const remaining = root.history.filter(function(existing) {
            return existing.liveId !== liveId;
        });
        root.history = [item].concat(remaining).slice(0, root.maxHistory);
        notification.closed.connect(function(reason) {
            root.expireLive(liveId);
        });
        if (root.historyLoaded)
            root.persistHistory();
    }

    function expireLive(liveId) {
        root.history = root.history.map(function(item) {
            if (item.liveId !== liveId)
                return item;
            const copy = Object.assign({}, item);
            copy.actionsExpired = (copy.actions || []).length > 0;
            copy.actions = [];
            copy.liveNotification = null;
            return copy;
        });
    }

    function closeLiveNotification(notification) {
        if (!notification)
            return;
        try {
            notification.tracked = false;
            if (typeof notification.dismiss === "function")
                notification.dismiss();
        } catch (exception) {
            // The source application may already have destroyed the live object.
        }
    }

    function serializableHistory() {
        return root.history.filter(function(item) {
            return item.persistable !== false;
        }).slice(0, root.maxHistory).map(function(item) {
            const imageValue = String(item.image || "");
            return {
                "key": item.key,
                "appName": item.appName,
                "desktopEntry": item.desktopEntry || "",
                "summary": item.summary,
                "body": item.body,
                "image": imageValue.startsWith("data:") ? "" : imageValue,
                "urgency": Number(item.urgency) || 0,
                "timestamp": Number(item.timestamp) || Date.now(),
                "unread": item.unread === true
            };
        });
    }

    function persistHistory() {
        if (!root.historyLoaded)
            return;
        if (historyWriteProcess.running) {
            root.historyWritePending = true;
            return;
        }
        root.historyWritePending = false;
        root.historyWritePayload = JSON.stringify(root.serializableHistory());
        historyWriteProcess.exec([
            root.helperPath,
            "history",
            "replace",
            "-"
        ]);
    }

    function markAllRead() {
        if (root.unreadCount === 0)
            return;
        root.history = root.history.map(function(item) {
            const copy = Object.assign({}, item);
            copy.unread = false;
            return copy;
        });
        root.persistHistory();
    }

    function dismiss(item) {
        if (item.liveNotification) {
            root.closeLiveNotification(item.liveNotification);
        }
        root.history = root.history.filter(function(existing) { return existing.key !== item.key; });
        root.persistHistory();
    }

    function clearHistory() {
        const items = root.history.slice();
        for (let index = 0; index < items.length; index++) {
            if (items[index].liveNotification) {
                root.closeLiveNotification(items[index].liveNotification);
            }
        }
        root.history = [];
        root.persistHistory();
    }

    function configureHistory(maximum, days) {
        if (configureProcess.running)
            return;
        root.error = "";
        configureProcess.exec([
            root.helperPath,
            "configure",
            "--max-history", String(maximum),
            "--retention-days", String(days)
        ]);
    }

    function ageLabel(timestamp) {
        const seconds = Math.max(0, Math.floor((Date.now() - Number(timestamp || Date.now())) / 1000));
        if (seconds < 60)
            return "now";
        if (seconds < 3600)
            return Math.floor(seconds / 60) + "m";
        if (seconds < 86400)
            return Math.floor(seconds / 3600) + "h";
        return Math.floor(seconds / 86400) + "d";
    }

    Process {
        id: readProcess
        stdout: StdioCollector {
            onStreamFinished: {
                root.quiet = text.trim() === "on";
                root.loaded = true;
            }
        }
        onExited: function(exitCode) {
            if (exitCode !== 0)
                root.error = "Could not read Quiet mode.";
        }
    }

    Process {
        id: writeProcess
        onExited: function(exitCode) {
            if (exitCode !== 0) {
                root.error = "Could not save Quiet mode.";
                root.refresh();
            } else if (root.quiet !== root.savedQuiet) {
                root.persistQuiet();
            }
        }
    }

    Process {
        id: historyReadProcess
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const value = JSON.parse(text || "{}");
                    const settings = value.settings || {};
                    root.maxHistory = Math.max(1, Math.min(500, Number(settings.max_history) || 80));
                    root.retentionDays = Math.max(1, Math.min(365, Number(settings.retention_days) || 7));
                    const cutoff = Date.now() - root.retentionDays * 86400000;
                    const restored = (value.history || []).filter(function(item) {
                        return Number(item.timestamp) >= cutoff;
                    }).map(function(item) {
                        return {
                            "key": item.key || "restored-" + Math.random(),
                            "liveId": -1,
                            "appName": item.appName || "Notification",
                            "desktopEntry": item.desktopEntry || "",
                            "summary": item.summary || "",
                            "body": item.body || "",
                            "image": item.image || "",
                            "urgency": Number(item.urgency) || 0,
                            "timestamp": Number(item.timestamp) || Date.now(),
                            "unread": item.unread === true,
                            "actions": [],
                            "actionsExpired": false,
                            "liveNotification": null,
                            "persistable": true,
                            "restored": true
                        };
                    });
                    const liveItems = root.history.filter(function(item) { return !item.restored; });
                    const liveKeys = new Set(liveItems.map(function(item) { return item.key; }));
                    root.history = liveItems.concat(restored.filter(function(item) {
                        return !liveKeys.has(item.key);
                    })).sort(function(first, second) {
                        return second.timestamp - first.timestamp;
                    }).slice(0, root.maxHistory);
                    root.historyLoaded = true;
                    root.persistHistory();
                } catch (exception) {
                    root.error = "Could not restore notification history.";
                }
            }
        }
        onExited: function(exitCode) {
            if (exitCode !== 0)
                root.error = "Could not restore notification history.";
        }
    }

    Process {
        id: historyWriteProcess
        stdinEnabled: true
        onStarted: write(root.historyWritePayload + "\n")
        onExited: function(exitCode) {
            if (exitCode !== 0)
                root.error = "Could not save notification history.";
            if (root.historyWritePending)
                root.persistHistory();
        }
    }

    Process {
        id: configureProcess
        onExited: function(exitCode) {
            if (exitCode !== 0)
                root.error = "Could not save notification history settings.";
            root.refreshHistory();
        }
    }

    Component.onCompleted: {
        root.refresh();
        root.refreshHistory();
    }
}
