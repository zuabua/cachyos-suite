import QtQuick

Item {
    id: root

    property bool loaded: false
    property bool configured: false
    property var backend: ({})
    property var repository: null
    property var sources: []
    property var snapshots: []
    property var schedule: ({ frequency: "off", lastOutcome: "never", nextRunAt: null })
    property var retention: ({ enabled: false, keepHourly: 24, keepDaily: 7,
        keepWeekly: 5, keepMonthly: 12, keepYearly: 3, lastOutcome: "never" })
    property var retentionPlan: null
    property var progress: ({ running: false, operation: "", phase: "", outcome: "idle", percentDone: 0,
        filesDone: 0, totalFiles: 0, bytesDone: 0, totalBytes: 0, secondsRemaining: null })
    property string activeSnapshotId: ""
    property var snapshotItems: []
    property string error: ""
    property string feedback: ""
    property string activeOperation: ""
    readonly property bool busy: statusCommand.running || snapshotsCommand.running
        || contentsCommand.running || retentionPreviewCommand.running
        || operationCommand.running || progress.running === true
    readonly property bool contentLoading: contentsCommand.running
    readonly property bool retentionLoading: retentionPreviewCommand.running
    readonly property int availableSourceCount: sources.filter(function(source) {
        return source.available === true;
    }).length
    readonly property var lastSnapshot: snapshots.length > 0 ? snapshots[0] : null

    signal secretsAccepted()
    signal operationSucceeded(string operation)

    function refresh() {
        if (root.busy)
            return false;
        root.error = "";
        return statusCommand.execute(["status"]);
    }

    function executeOperation(name, argumentsValue, payload) {
        if (root.busy)
            return false;
        root.activeOperation = name;
        root.error = "";
        root.feedback = "";
        const input = payload === undefined || payload === null
            ? "" : JSON.stringify(payload) + "\n";
        const started = operationCommand.execute(argumentsValue, input);
        if (started && input.length > 0)
            root.secretsAccepted();
        return started;
    }

    function createRepository(endpoint, bucket, repositoryPath, keyId,
                              applicationKey, repositoryPassword, recoveryFile) {
        return root.executeOperation("create", ["setup", "--recovery-file", recoveryFile], {
            endpoint: endpoint,
            bucket: bucket,
            repository_path: repositoryPath,
            key_id: keyId,
            application_key: applicationKey,
            repository_password: repositoryPassword
        });
    }

    function connectRepository(endpoint, bucket, repositoryPath, keyId,
                               applicationKey, repositoryPassword) {
        return root.executeOperation("connect", ["connect"], {
            endpoint: endpoint,
            bucket: bucket,
            repository_path: repositoryPath,
            key_id: keyId,
            application_key: applicationKey,
            repository_password: repositoryPassword
        });
    }

    function connectRecoveryFile(path) {
        return root.executeOperation("recover", ["connect", "--recovery-file", path], null);
    }

    function addSource(path) {
        return root.executeOperation("add-source", ["source", "add", path], null);
    }

    function removeSource(path) {
        return root.executeOperation("remove-source", ["source", "remove", path], null);
    }

    function runBackup() {
        return root.executeOperation("backup", ["run"], null);
    }

    function checkRepository() {
        return root.executeOperation("check", ["check"], null);
    }

    function disconnect() {
        return root.executeOperation("disconnect", ["reset", "--confirm"], null);
    }

    function setSchedule(frequency) {
        return root.executeOperation("schedule", ["schedule", "set", frequency], null);
    }

    function setRetention(policy) {
        root.retentionPlan = null;
        return root.executeOperation("retention-set", [
            "retention", "set",
            "--keep-hourly", String(policy.keepHourly),
            "--keep-daily", String(policy.keepDaily),
            "--keep-weekly", String(policy.keepWeekly),
            "--keep-monthly", String(policy.keepMonthly),
            "--keep-yearly", String(policy.keepYearly)
        ], null);
    }

    function previewRetention() {
        if (root.busy)
            return false;
        root.error = "";
        root.feedback = "";
        root.retentionPlan = null;
        return retentionPreviewCommand.execute(["retention", "preview"]);
    }

    function applyRetention() {
        if (root.repository === null || root.retentionPlan === null)
            return false;
        const identity = root.repository.bucket + "/" + root.repository.repositoryPath;
        return root.executeOperation("retention-apply", [
            "retention", "apply", "--confirm", identity,
            "--preview-token", root.retentionPlan.previewToken
        ], null);
    }

    function disableRetention() {
        root.retentionPlan = null;
        return root.executeOperation("retention-disable", ["retention", "disable"], null);
    }

    function loadSnapshot(snapshotId) {
        if (root.busy)
            return false;
        root.activeSnapshotId = snapshotId;
        root.snapshotItems = [];
        root.error = "";
        root.feedback = "";
        return contentsCommand.execute(["files", snapshotId]);
    }

    function closeSnapshot() {
        if (root.contentLoading)
            return;
        root.activeSnapshotId = "";
        root.snapshotItems = [];
    }

    function restoreSnapshot(snapshotId, toHome, targetRoot, includes, conflict,
                             fullSnapshot) {
        const argumentsValue = ["restore", snapshotId];
        if (toHome)
            argumentsValue.push("--to-home");
        else
            argumentsValue.push("--target-root", targetRoot);
        if (fullSnapshot)
            argumentsValue.push("--all");
        else
            includes.forEach(function(path) {
                argumentsValue.push("--include", path);
            });
        argumentsValue.push("--conflict", conflict);
        return root.executeOperation("restore", argumentsValue, null);
    }

    function successMessage(operation, value) {
        if (operation === "create")
            return "Encrypted repository created. Save the recovery record in your password manager.";
        if (operation === "connect" || operation === "recover")
            return "Existing repository connected.";
        if (operation === "add-source")
            return value.changed === false ? "That source was already selected." : "Backup source added.";
        if (operation === "remove-source")
            return "Backup source removed from future snapshots.";
        if (operation === "backup")
            return "Backup completed successfully.";
        if (operation === "check")
            return "Repository structure is healthy.";
        if (operation === "restore")
            return "Restore completed: " + Number(value.filesPlaced || 0) + " item"
                + (Number(value.filesPlaced || 0) === 1 ? "" : "s") + " placed"
                + (Number(value.conflictsSkipped || 0) > 0
                    ? " · " + Number(value.conflictsSkipped) + " conflicts skipped" : "") + ".";
        if (operation === "disconnect")
            return "This computer was disconnected. Remote backups were preserved.";
        if (operation === "schedule")
            return "Automatic backup schedule updated.";
        if (operation === "retention-set")
            return "Retention policy saved. Preview it before enabling automatic cleanup.";
        if (operation === "retention-apply")
            return "Retention applied and automatic cleanup enabled.";
        if (operation === "retention-disable")
            return "Automatic snapshot cleanup disabled. The saved policy was preserved.";
        return "Backup settings updated.";
    }

    HelperCommand {
        id: statusCommand
        helper: "cozy-protect"
        failureMessage: "Backup status could not be read."
        parseFailureMessage: failureMessage
        onSucceeded: function(value) {
            root.loaded = true;
            root.configured = value.configured === true;
            root.backend = value.backend || {};
            root.repository = value.repository || null;
            root.sources = Array.isArray(value.sources) ? value.sources : [];
            root.schedule = value.schedule || root.schedule;
            root.retention = value.retention || root.retention;
            root.progress = value.operation || root.progress;
            if (root.configured)
                snapshotsCommand.execute(["snapshots"]);
            else {
                root.snapshots = [];
                root.activeSnapshotId = "";
                root.snapshotItems = [];
            }
        }
        onFailed: function(message) {
            root.loaded = true;
            root.error = message;
        }
    }

    HelperCommand {
        id: snapshotsCommand
        helper: "cozy-protect"
        failureMessage: "Backup history could not be read."
        parseFailureMessage: failureMessage
        onSucceeded: function(value) {
            const values = Array.isArray(value.snapshots) ? value.snapshots.slice() : [];
            values.sort(function(first, second) {
                return String(second.time || "").localeCompare(String(first.time || ""));
            });
            root.snapshots = values;
        }
        onFailed: function(message) { root.error = message; }
    }

    HelperCommand {
        id: contentsCommand
        helper: "cozy-protect"
        failureMessage: "Snapshot contents could not be read."
        parseFailureMessage: failureMessage
        onSucceeded: function(value) {
            root.snapshotItems = Array.isArray(value.items) ? value.items : [];
        }
        onFailed: function(message) {
            root.snapshotItems = [];
            root.error = message;
        }
    }

    HelperCommand {
        id: retentionPreviewCommand
        helper: "cozy-protect"
        failureMessage: "The retention preview could not be created."
        parseFailureMessage: failureMessage
        onSucceeded: function(value) {
            root.retentionPlan = value || null;
            root.feedback = value && Number(value.removeCount || 0) > 0
                ? "Retention preview ready. Review every snapshot below before confirming."
                : "Retention preview ready. No snapshot currently expires under this policy.";
        }
        onFailed: function(message) {
            root.retentionPlan = null;
            root.error = message;
        }
    }

    HelperCommand {
        id: progressCommand
        helper: "cozy-protect"
        failureMessage: "Backup progress could not be read."
        parseFailureMessage: failureMessage
        onSucceeded: function(value) {
            const wasRunning = root.progress.running === true;
            root.progress = value || root.progress;
            if (wasRunning && root.progress.running !== true)
                Qt.callLater(function() { root.refresh(); });
        }
    }

    HelperCommand {
        id: operationCommand
        helper: "cozy-protect"
        stdinEnabled: true
        failureMessage: "The backup operation could not complete."
        parseFailureMessage: failureMessage
        onSucceeded: function(value) {
            const operation = root.activeOperation;
            root.feedback = root.successMessage(operation, value || {});
            if (operation === "retention-apply")
                root.retentionPlan = null;
            root.operationSucceeded(operation);
            root.activeOperation = "";
            root.progress = Object.assign({}, root.progress, { running: false });
            Qt.callLater(function() { root.refresh(); });
        }
        onFailed: function(message) {
            root.error = message;
            root.activeOperation = "";
        }
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.configured || root.progress.running === true
        triggeredOnStart: true
        onTriggered: if (!progressCommand.running) progressCommand.execute(["progress"])
    }

    Component.onCompleted: root.refresh()
}
