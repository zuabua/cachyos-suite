pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import Quickshell
import "../theme"

SettingsPage {
    id: root

    required property var controller
    property string setupMode: "choice"
    property string formError: ""
    property string snapshotQuery: ""
    property var restoreSelections: []
    property bool restoreFullSnapshot: false
    property string restoreDestination: "home"
    property string conflictPolicy: "fail"
    readonly property var filteredSnapshotItems: {
        const needle = root.snapshotQuery.trim().toLowerCase();
        const values = root.controller.snapshotItems.filter(function(item) {
            return needle.length === 0
                || String(item.path || "").toLowerCase().includes(needle);
        });
        return values.slice(0, 500);
    }

    component ChoiceButton: ActionButton { }

    function selectionContains(path) {
        return root.restoreSelections.indexOf(path) >= 0;
    }

    function toggleRestoreSelection(path) {
        root.restoreFullSnapshot = false;
        const selected = root.restoreSelections.slice();
        const existing = selected.indexOf(path);
        if (existing >= 0) {
            selected.splice(existing, 1);
            root.restoreSelections = selected;
            return;
        }
        const prefix = path.endsWith("/") ? path : path + "/";
        const withoutOverlap = selected.filter(function(value) {
            const valuePrefix = value.endsWith("/") ? value : value + "/";
            return !value.startsWith(prefix) && !path.startsWith(valuePrefix);
        });
        withoutOverlap.push(path);
        withoutOverlap.sort();
        root.restoreSelections = withoutOverlap;
    }

    function selectFullSnapshot() {
        root.restoreSelections = [];
        root.restoreFullSnapshot = true;
        root.formError = "";
    }

    function browseSnapshot(snapshotId) {
        root.snapshotQuery = "";
        root.restoreSelections = [];
        root.restoreFullSnapshot = false;
        root.restoreDestination = "home";
        root.conflictPolicy = "fail";
        root.formError = "";
        root.controller.loadSnapshot(snapshotId);
    }

    function closeSnapshot() {
        root.restoreSelections = [];
        root.restoreFullSnapshot = false;
        root.snapshotQuery = "";
        root.formError = "";
        root.controller.closeSnapshot();
    }

    function submitRestore() {
        root.formError = "";
        if (!root.restoreFullSnapshot && root.restoreSelections.length === 0) {
            root.formError = "Select at least one exact file or folder.";
            return;
        }
        if (root.restoreDestination === "alternate"
                && alternateRootField.text.trim().length === 0) {
            root.formError = "Enter an existing alternate restore root.";
            alternateRootField.focusInput();
            return;
        }
        root.controller.restoreSnapshot(
            root.controller.activeSnapshotId,
            root.restoreDestination === "home",
            alternateRootField.text.trim(),
            root.restoreSelections.slice(),
            root.conflictPolicy,
            root.restoreFullSnapshot);
    }

    function formatBytes(value) {
        const bytes = Number(value || 0);
        if (bytes < 1024) return bytes + " B";
        if (bytes < 1024 * 1024) return (bytes / 1024).toFixed(1) + " KiB";
        if (bytes < 1024 * 1024 * 1024) return (bytes / (1024 * 1024)).toFixed(1) + " MiB";
        return (bytes / (1024 * 1024 * 1024)).toFixed(1) + " GiB";
    }

    function operationLabel(value) {
        return value === "backup" ? "Backing up"
            : value === "restore" ? "Restoring"
            : value === "check" ? "Checking repository"
            : value === "cleanup" ? "Cleaning repository" : "Backup operation";
    }

    function scheduleDetail() {
        const schedule = root.controller.schedule || {};
        if (schedule.frequency === "off")
            return "Automatic backups are off. Manual Back up now remains available.";
        const next = schedule.nextRunAt ? new Date(schedule.nextRunAt).toLocaleString() : "calculating";
        return "Next " + schedule.frequency + " run: " + next
            + (schedule.lastOutcome && schedule.lastOutcome !== "never"
                ? " · last outcome: " + schedule.lastOutcome : "");
    }

    function retentionMatches(hourly, daily, weekly, monthly, yearly) {
        const policy = root.controller.retention || {};
        return Number(policy.keepHourly) === hourly
            && Number(policy.keepDaily) === daily
            && Number(policy.keepWeekly) === weekly
            && Number(policy.keepMonthly) === monthly
            && Number(policy.keepYearly) === yearly;
    }

    function retentionDetail() {
        const policy = root.controller.retention || {};
        return "Keep up to " + Number(policy.keepHourly || 0) + " hourly · "
            + Number(policy.keepDaily || 0) + " daily · "
            + Number(policy.keepWeekly || 0) + " weekly · "
            + Number(policy.keepMonthly || 0) + " monthly · "
            + Number(policy.keepYearly || 0) + " yearly snapshots. Periods overlap, "
            + "so the actual retained total is usually lower.";
    }

    function retentionRemoveCount() {
        return root.controller.retentionPlan === null
            ? 0 : Number(root.controller.retentionPlan.removeCount || 0);
    }

    function clearSecrets() {
        applicationKeyField.text = "";
        repositoryPasswordField.text = "";
    }

    function requireText(field, message) {
        if (field.text.trim().length > 0)
            return true;
        root.formError = message;
        field.focusInput();
        return false;
    }

    function submitDetails(createNew) {
        if (root.controller.busy)
            return;
        root.formError = "";
        if (!root.requireText(endpointField, "Enter the bucket's HTTPS S3 endpoint.")) return;
        if (!root.requireText(bucketField, "Enter the existing Backblaze bucket name.")) return;
        if (!root.requireText(repositoryPathField, "Enter a repository path.")) return;
        if (!root.requireText(keyIdField, "Enter the application-key ID.")) return;
        if (!root.requireText(applicationKeyField, "Enter the secret application key.")) return;
        if (!createNew && !root.requireText(repositoryPasswordField,
                "Enter the existing repository password.")) return;
        if (createNew && !root.requireText(recoveryFileField,
                "Choose a new recovery-record path in an existing private folder.")) return;
        if (createNew) {
            root.controller.createRepository(
                endpointField.text.trim(), bucketField.text.trim(),
                repositoryPathField.text.trim(), keyIdField.text.trim(),
                applicationKeyField.text, repositoryPasswordField.text,
                recoveryFileField.text.trim());
        } else {
            root.controller.connectRepository(
                endpointField.text.trim(), bucketField.text.trim(),
                repositoryPathField.text.trim(), keyIdField.text.trim(),
                applicationKeyField.text, repositoryPasswordField.text);
        }
    }

    function submitRecovery() {
        root.formError = "";
        if (!root.requireText(recoveryInput, "Enter the path to the private recovery record."))
            return;
        root.controller.connectRecoveryFile(recoveryInput.text.trim());
    }

    Connections {
        target: root.controller
        function onSecretsAccepted() { root.clearSecrets(); }
        function onOperationSucceeded(operation) {
            if (operation === "add-source")
                sourceField.text = "";
            else if (operation === "restore") {
                root.restoreSelections = [];
                root.restoreFullSnapshot = false;
            }
        }
        function onConfiguredChanged() {
            if (root.controller.configured)
                root.setupMode = "choice";
        }
    }

    SettingsCard {
        width: parent.width
        title: root.controller.configured ? "Protected with Backblaze B2" : "Encrypted cloud backups"
        description: root.controller.configured && root.controller.repository !== null
            ? root.controller.repository.bucket + "/" + root.controller.repository.repositoryPath
                + "\n" + root.controller.repository.endpoint
            : "Create a new encrypted Restic repository or reconnect one you already own. Cozy starts with no selected folders and never creates assumed personal directories."

        Row {
            width: parent.width
            spacing: Theme.spaceSm
            visible: root.controller.configured

            ChoiceButton {
                width: (parent.width - Theme.spaceSm * 2) / 3
                label: root.controller.snapshots.length + " snapshot"
                    + (root.controller.snapshots.length === 1 ? "" : "s")
                detail: root.controller.lastSnapshot === null
                    ? "no backup yet" : String(root.controller.lastSnapshot.time || "latest backup")
                available: false
            }
            ChoiceButton {
                width: (parent.width - Theme.spaceSm * 2) / 3
                label: root.controller.availableSourceCount + " available"
                detail: root.controller.sources.length + " selected source"
                    + (root.controller.sources.length === 1 ? "" : "s")
                available: false
            }
            ChoiceButton {
                width: (parent.width - Theme.spaceSm * 2) / 3
                label: root.controller.backend.resticAvailable === true
                    && root.controller.backend.keyringAvailable === true ? "Ready" : "Needs attention"
                detail: "backend"
                available: false
            }
        }
    }

    SettingsCard {
        width: parent.width
        visible: !root.controller.configured && root.setupMode === "choice"
        title: "Choose how to begin"
        description: "A new repository creates fresh encryption keys. Connecting preserves the snapshots already stored at that bucket path."

        Row {
            width: parent.width
            spacing: Theme.spaceSm

            ChoiceButton {
                width: (parent.width - Theme.spaceSm * 2) / 3
                label: "Create new"
                detail: "new encryption"
                available: !root.controller.busy
                onChosen: root.setupMode = "create"
            }
            ChoiceButton {
                width: (parent.width - Theme.spaceSm * 2) / 3
                label: "Connect existing"
                detail: "enter saved fields"
                available: !root.controller.busy
                onChosen: root.setupMode = "connect"
            }
            ChoiceButton {
                width: (parent.width - Theme.spaceSm * 2) / 3
                label: "Recovery file"
                detail: "private JSON record"
                available: !root.controller.busy
                onChosen: root.setupMode = "recovery"
            }
        }
    }

    SettingsCard {
        width: parent.width
        visible: !root.controller.configured
            && (root.setupMode === "create" || root.setupMode === "connect")
        title: root.setupMode === "create" ? "Create an encrypted repository" : "Connect an existing repository"
        description: root.setupMode === "create"
            ? "The bucket must already exist. Leave the repository password empty to generate one. The recovery destination folder must already exist, and the file itself must be new."
            : "Use the original endpoint, bucket, repository path, and repository password. A replacement B2 application key may be used after credential rotation."

        FormField {
            id: endpointField
            width: parent.width
            label: "B2 S3 ENDPOINT"
            placeholder: "https://s3.eu-central-003.backblazeb2.com"
            inputMethodHints: Qt.ImhUrlCharactersOnly | Qt.ImhNoAutoUppercase
        }
        Row {
            width: parent.width
            spacing: Theme.spaceSm
            FormField {
                id: bucketField
                width: (parent.width - Theme.spaceSm) / 2
                label: "EXISTING BUCKET"
                placeholder: "desktop-backups"
                inputMethodHints: Qt.ImhNoAutoUppercase
            }
            FormField {
                id: repositoryPathField
                width: (parent.width - Theme.spaceSm) / 2
                label: "REPOSITORY PATH"
                text: "cozy/restic"
                placeholder: "cozy/restic"
                inputMethodHints: Qt.ImhNoAutoUppercase
            }
        }
        FormField {
            id: keyIdField
            width: parent.width
            label: "APPLICATION-KEY ID"
            placeholder: "Backblaze key ID"
            inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
        }
        FormField {
            id: applicationKeyField
            width: parent.width
            label: "SECRET APPLICATION KEY"
            placeholder: "Stored in the desktop keyring"
            echoMode: TextInput.Password
            inputMethodHints: Qt.ImhHiddenText | Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
        }
        FormField {
            id: repositoryPasswordField
            width: parent.width
            label: root.setupMode === "create" ? "REPOSITORY PASSWORD · OPTIONAL" : "REPOSITORY PASSWORD"
            placeholder: root.setupMode === "create" ? "Leave empty to generate" : "Required to decrypt the repository"
            echoMode: TextInput.Password
            inputMethodHints: Qt.ImhHiddenText | Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
        }
        FormField {
            id: recoveryFileField
            width: parent.width
            visible: root.setupMode === "create"
            label: "NEW RECOVERY-RECORD FILE"
            placeholder: "/existing/private/folder/cozy-recovery.json"
            inputMethodHints: Qt.ImhNoAutoUppercase
        }
        Row {
            spacing: Theme.spaceSm
            ChoiceButton {
                label: root.controller.busy ? "Working…"
                    : root.setupMode === "create" ? "Create repository" : "Connect repository"
                available: !root.controller.busy
                onChosen: root.submitDetails(root.setupMode === "create")
            }
            ChoiceButton {
                label: "Back"
                available: !root.controller.busy
                onChosen: {
                    root.clearSecrets();
                    root.formError = "";
                    root.setupMode = "choice";
                }
            }
        }
    }

    SettingsCard {
        width: parent.width
        visible: !root.controller.configured && root.setupMode === "recovery"
        title: "Connect from a recovery record"
        description: "The record must be a private regular file owned by you. Cozy reads it directly and never displays its credentials."
        FormField {
            id: recoveryInput
            width: parent.width
            label: "RECOVERY-RECORD FILE"
            placeholder: "/path/to/cozy-recovery.json"
            inputMethodHints: Qt.ImhNoAutoUppercase
            onAccepted: root.submitRecovery()
        }
        Row {
            spacing: Theme.spaceSm
            ChoiceButton {
                label: root.controller.busy ? "Connecting…" : "Connect recovery"
                available: !root.controller.busy
                onChosen: root.submitRecovery()
            }
            ChoiceButton {
                label: "Back"
                available: !root.controller.busy
                onChosen: {
                    root.formError = "";
                    root.setupMode = "choice";
                }
            }
        }
    }

    SettingsCard {
        width: parent.width
        visible: root.controller.configured
        title: "Backup sources"
        description: "Select only existing files or folders beneath your home directory. Missing selections remain unavailable and are never recreated."

        Column {
            width: parent.width
            spacing: Theme.spaceXs

            Repeater {
                model: root.controller.sources
                Rectangle {
                    required property var modelData
                    width: parent.width
                    height: 42
                    radius: Theme.styledRadius(10, Theme.radiusSmall)
                    color: Theme.surfaceHover

                    Column {
                        anchors.left: parent.left
                        anchors.leftMargin: Theme.spaceMd
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - removeSource.width - Theme.spaceXl
                        spacing: 1
                        Text {
                            width: parent.width
                            text: modelData.path
                            color: Theme.text
                            font.family: Theme.fontFamily
                            font.weight: Theme.strongWeight
                            font.pixelSize: Theme.fontSize(10)
                            elide: Text.ElideMiddle
                        }
                        Text {
                            text: modelData.available ? "Available" : "Unavailable · will not be recreated"
                            color: modelData.available ? Theme.sage : Theme.warning
                            font.family: Theme.fontFamily
                            font.weight: Theme.bodyWeight
                            font.pixelSize: Theme.fontSize(8)
                        }
                    }
                    ConfirmationAction {
                        id: removeSource
                        anchors.right: parent.right
                        anchors.rightMargin: Theme.spaceSm
                        anchors.verticalCenter: parent.verticalCenter
                        label: "remove"
                        confirmationLabel: "remove?"
                        available: !root.controller.busy
                        onConfirmed: root.controller.removeSource(modelData.path)
                    }
                }
            }

            EmptyState {
                width: parent.width
                height: 52
                visible: root.controller.sources.length === 0
                text: "No folders selected. Cozy will not guess or create any."
            }
        }

        Row {
            width: parent.width
            spacing: Theme.spaceSm
            FormField {
                id: sourceField
                width: parent.width - addSourceButton.width - Theme.spaceSm
                placeholder: "~/Documents or /home/name/Documents/Testfolder"
                inputMethodHints: Qt.ImhNoAutoUppercase
                onAccepted: {
                    if (text.trim().length > 0 && !root.controller.busy)
                        root.controller.addSource(text.trim());
                }
            }
            ChoiceButton {
                id: addSourceButton
                width: 100
                label: "Add source"
                available: sourceField.text.trim().length > 0 && !root.controller.busy
                onChosen: root.controller.addSource(sourceField.text.trim())
            }
        }
    }

    SettingsCard {
        width: parent.width
        visible: root.controller.configured
        title: "Automatic backups"
        description: root.scheduleDetail()

        Row {
            width: parent.width
            spacing: Theme.spaceSm
            Repeater {
                model: [
                    { value: "off", label: "Off", detail: "manual only" },
                    { value: "hourly", label: "Hourly", detail: "every hour" },
                    { value: "daily", label: "Daily", detail: "every day" },
                    { value: "weekly", label: "Weekly", detail: "every week" }
                ]
                ChoiceButton {
                    required property var modelData
                    width: (parent.width - Theme.spaceSm * 3) / 4
                    label: modelData.label
                    detail: modelData.detail
                    selected: root.controller.schedule.frequency === modelData.value
                    available: !root.controller.busy && (modelData.value === "off"
                        || root.controller.availableSourceCount > 0)
                    unavailableReason: "Select at least one available source before enabling automation."
                    onChosen: root.controller.setSchedule(modelData.value)
                }
            }
        }

        Column {
            width: parent.width
            spacing: Theme.spaceXs
            visible: root.controller.progress.running === true
                && root.controller.progress.operation !== "restore"

            Item {
                width: parent.width
                height: Math.max(progressTitle.implicitHeight, progressPercent.implicitHeight)
                Text {
                    id: progressTitle
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.operationLabel(root.controller.progress.operation)
                    color: Theme.text
                    font.family: Theme.fontFamily
                    font.weight: Theme.strongWeight
                    font.pixelSize: Theme.fontSize(10)
                }
                Text {
                    id: progressPercent
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: Math.round(Number(root.controller.progress.percentDone || 0) * 100) + "%"
                    color: Theme.accent
                    font.family: Theme.monoFamily
                    font.weight: Theme.strongWeight
                    font.pixelSize: Theme.fontSize(9)
                }
            }

            Rectangle {
                width: parent.width
                height: 5
                radius: Theme.styledRadius(3, Theme.radiusSmall)
                color: Theme.withAlpha(Theme.background, "90")
                Rectangle {
                    width: parent.width * Math.max(0, Math.min(1,
                        Number(root.controller.progress.percentDone || 0)))
                    height: parent.height
                    radius: parent.radius
                    color: Theme.accent
                    Behavior on width { NumberAnimation { duration: Theme.animationFast } }
                }
            }

            Text {
                width: parent.width
                text: Number(root.controller.progress.totalFiles || 0) > 0
                    ? Number(root.controller.progress.filesDone || 0) + " / "
                        + Number(root.controller.progress.totalFiles) + " files · "
                        + root.formatBytes(root.controller.progress.bytesDone) + " / "
                        + root.formatBytes(root.controller.progress.totalBytes)
                        + (root.controller.progress.secondsRemaining !== null
                            ? " · about " + Math.ceil(Number(root.controller.progress.secondsRemaining) / 60)
                                + " min remaining" : "")
                    : "Preparing encrypted " + String(root.controller.progress.operation || "operation") + "…"
                color: Theme.textMuted
                font.family: Theme.monoFamily
                font.weight: Theme.bodyWeight
                font.pixelSize: Theme.fontSize(8)
                wrapMode: Text.Wrap
            }
        }

        FeedbackText {
            width: parent.width
            visible: root.controller.progress.running !== true
                && root.controller.progress.outcome !== "idle"
            tone: root.controller.progress.outcome === "failure" ? "warning" : "neutral"
            text: "Last " + (root.controller.progress.operation || "backup operation")
                + ": " + root.controller.progress.outcome
        }
    }

    SettingsCard {
        width: parent.width
        visible: root.controller.configured
        title: "Snapshot retention"
        description: root.retentionDetail()

        Row {
            width: parent.width
            spacing: Theme.spaceSm
            Repeater {
                model: [
                    { label: "Compact", detail: "short history", keepHourly: 6,
                        keepDaily: 7, keepWeekly: 4, keepMonthly: 6, keepYearly: 1 },
                    { label: "Balanced", detail: "recommended", keepHourly: 24,
                        keepDaily: 7, keepWeekly: 5, keepMonthly: 12, keepYearly: 3 },
                    { label: "Extended", detail: "long history", keepHourly: 48,
                        keepDaily: 14, keepWeekly: 8, keepMonthly: 24, keepYearly: 5 }
                ]
                ChoiceButton {
                    required property var modelData
                    width: (parent.width - Theme.spaceSm * 2) / 3
                    label: modelData.label
                    detail: modelData.detail
                    selected: root.retentionMatches(
                        modelData.keepHourly, modelData.keepDaily, modelData.keepWeekly,
                        modelData.keepMonthly, modelData.keepYearly)
                    available: !root.controller.busy
                    onChosen: root.controller.setRetention(modelData)
                }
            }
        }

        Rectangle {
            width: parent.width
            implicitHeight: retentionState.implicitHeight + Theme.spaceMd * 2
            radius: Theme.styledRadius(10, Theme.radiusSmall)
            color: root.controller.retention.enabled ? Theme.accentSoft : Theme.surfaceHover
            Text {
                id: retentionState
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: Theme.spaceMd
                anchors.verticalCenter: parent.verticalCenter
                text: root.controller.retention.enabled
                    ? "Automatic cleanup is enabled after successful scheduled backups."
                        + (root.controller.retention.lastOutcome !== "never"
                            ? " Last cleanup: " + root.controller.retention.lastOutcome + "." : "")
                    : "Automatic cleanup is disabled. Save a policy, preview its exact result, then confirm once to enable it."
                color: root.controller.retention.enabled ? Theme.accent : Theme.textMuted
                font.family: Theme.fontFamily
                font.weight: Theme.bodyWeight
                font.pixelSize: Theme.fontSize(9)
                wrapMode: Text.Wrap
            }
        }

        Row {
            width: parent.width
            spacing: Theme.spaceSm
            ChoiceButton {
                label: root.controller.retentionLoading ? "Previewing…" : "Preview cleanup"
                detail: "no changes made"
                available: !root.controller.busy
                onChosen: root.controller.previewRetention()
            }
            ConfirmationAction {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.controller.retention.enabled
                label: "disable automatic cleanup"
                confirmationLabel: "disable cleanup?"
                available: !root.controller.busy
                onConfirmed: root.controller.disableRetention()
            }
        }

        Column {
            width: parent.width
            spacing: Theme.spaceSm
            visible: root.controller.retentionPlan !== null

            Text {
                width: parent.width
                text: root.controller.retentionPlan === null ? ""
                    : "Keep " + Number(root.controller.retentionPlan.keepCount || 0)
                        + " · remove " + Number(root.controller.retentionPlan.removeCount || 0)
                        + (Number(root.controller.retentionPlan.removeCount || 0) > 0
                            ? " · unreferenced chunks will be pruned" : " · nothing will be deleted")
                color: root.retentionRemoveCount() > 0
                    ? Theme.warning : Theme.sage
                font.family: Theme.monoFamily
                font.weight: Theme.strongWeight
                font.pixelSize: Theme.fontSize(9)
                wrapMode: Text.Wrap
            }

            Rectangle {
                width: parent.width
                height: Math.min(180, Math.max(54,
                    root.retentionRemoveCount() * 38 + 12))
                radius: Theme.styledRadius(10, Theme.radiusSmall)
                color: Theme.withAlpha(Theme.background, "90")
                border.width: 1
                border.color: Theme.border
                clip: true

                Flickable {
                    anchors.fill: parent
                    anchors.margins: Theme.spaceXs
                    contentHeight: retentionRemovalColumn.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded; width: 5 }

                    Column {
                        id: retentionRemovalColumn
                        width: parent.width - Theme.spaceSm
                        spacing: 1
                        Repeater {
                            model: root.controller.retentionPlan === null
                                ? [] : root.controller.retentionPlan.remove
                            Rectangle {
                                required property var modelData
                                width: parent.width
                                height: 36
                                radius: Theme.styledRadius(8, Theme.radiusSmall)
                                color: Theme.surfaceHover
                                Text {
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.margins: Theme.spaceSm
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: String(modelData.time || "Unknown time")
                                        + " · " + String(modelData.shortId || "snapshot")
                                    color: Theme.text
                                    font.family: Theme.monoFamily
                                    font.weight: Theme.bodyWeight
                                    font.pixelSize: Theme.fontSize(8)
                                    elide: Text.ElideRight
                                }
                            }
                        }
                        EmptyState {
                            width: parent.width
                            height: 44
                            visible: root.controller.retentionPlan !== null
                                && Number(root.controller.retentionPlan.removeCount || 0) === 0
                            text: "No snapshots expire under this policy yet."
                        }
                    }
                }
            }

            Rectangle {
                width: parent.width
                implicitHeight: retentionReview.implicitHeight + Theme.spaceMd * 2
                radius: Theme.styledRadius(10, Theme.radiusSmall)
                color: root.retentionRemoveCount() > 0
                    ? Theme.withAlpha(Theme.danger, "18") : Theme.surfaceHover
                Text {
                    id: retentionReview
                    anchors.left: parent.left
                    anchors.right: retentionConfirm.left
                    anchors.margins: Theme.spaceMd
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.retentionRemoveCount() > 0
                        ? "Apply this exact preview, prune unused data, verify the repository, and enable future scheduled cleanup."
                        : "Enable this policy for future scheduled backups. No snapshot is currently selected for removal."
                    color: Theme.textMuted
                    font.family: Theme.fontFamily
                    font.weight: Theme.bodyWeight
                    font.pixelSize: Theme.fontSize(9)
                    wrapMode: Text.Wrap
                }
                ConfirmationAction {
                    id: retentionConfirm
                    anchors.right: parent.right
                    anchors.rightMargin: Theme.spaceMd
                    anchors.verticalCenter: parent.verticalCenter
                    label: root.controller.activeOperation === "retention-apply"
                        ? "applying…" : "apply & enable"
                    confirmationLabel: "confirm cleanup"
                    available: !root.controller.busy
                        && root.controller.retentionPlan !== null
                    onConfirmed: root.controller.applyRetention()
                }
            }
        }
    }

    SettingsCard {
        width: parent.width
        visible: root.controller.configured
        title: root.controller.activeSnapshotId.length > 0
            ? "Restore from " + root.controller.activeSnapshotId.slice(0, 8)
            : "Snapshots and restore"
        description: root.controller.activeSnapshotId.length > 0
            ? "Restore the full snapshot in one action, or select exact files and folders. Choosing an exact path turns full-snapshot mode off."
            : "Open a snapshot to browse its contents and restore only what you choose. Snapshot metadata never exposes the original hostname or absolute home path."

        Column {
            width: parent.width
            spacing: Theme.spaceXs
            visible: root.controller.activeSnapshotId.length === 0

            Repeater {
                model: root.controller.snapshots.slice(0, 20)
                Rectangle {
                    required property var modelData
                    width: parent.width
                    height: 46
                    radius: Theme.styledRadius(10, Theme.radiusSmall)
                    color: Theme.surfaceHover

                    Column {
                        anchors.left: parent.left
                        anchors.leftMargin: Theme.spaceMd
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - browseSnapshotButton.width - Theme.spaceXl
                        spacing: 1
                        Text {
                            width: parent.width
                            text: String(modelData.time || "Unknown backup time")
                            color: Theme.text
                            font.family: Theme.fontFamily
                            font.weight: Theme.strongWeight
                            font.pixelSize: Theme.fontSize(10)
                            elide: Text.ElideRight
                        }
                        Text {
                            text: "Snapshot " + String(modelData.shortId || modelData.id.slice(0, 8))
                            color: Theme.textMuted
                            font.family: Theme.monoFamily
                            font.weight: Theme.bodyWeight
                            font.pixelSize: Theme.fontSize(8)
                        }
                    }
                    ChoiceButton {
                        id: browseSnapshotButton
                        anchors.right: parent.right
                        anchors.rightMargin: Theme.spaceSm
                        anchors.verticalCenter: parent.verticalCenter
                        label: "Browse"
                        available: !root.controller.busy
                        onChosen: root.browseSnapshot(modelData.id)
                    }
                }
            }

            EmptyState {
                width: parent.width
                height: 58
                visible: root.controller.snapshots.length === 0
                text: root.controller.busy ? "Reading backup history…"
                    : "No snapshots are stored yet. Run a backup after selecting a source."
            }
            FeedbackText {
                width: parent.width
                visible: root.controller.snapshots.length > 20
                text: "Showing the newest 20 snapshots here. Retention preview lists every snapshot selected for cleanup."
            }
        }

        Column {
            width: parent.width
            spacing: Theme.spaceMd
            visible: root.controller.activeSnapshotId.length > 0

            Row {
                width: parent.width
                spacing: Theme.spaceSm
                ChoiceButton {
                    width: 138
                    label: "Back to snapshots"
                    available: !root.controller.busy
                    onChosen: root.closeSnapshot()
                }
                ChoiceButton {
                    width: 120
                    label: "Full snapshot"
                    selected: root.restoreFullSnapshot
                    available: !root.controller.busy
                        && root.controller.snapshotItems.length > 0
                    unavailableReason: "Wait for the snapshot contents to load."
                    onChosen: root.selectFullSnapshot()
                }
                FormField {
                    id: snapshotSearch
                    width: parent.width - 258 - Theme.spaceSm * 2
                    placeholder: "Filter this snapshot…"
                    text: root.snapshotQuery
                    onTextChanged: root.snapshotQuery = text
                }
            }

            Rectangle {
                width: parent.width
                height: 250
                radius: Theme.styledRadius(11, Theme.radiusSmall)
                color: Theme.withAlpha(Theme.background, "90")
                border.width: 1
                border.color: Theme.border
                clip: true

                Flickable {
                    anchors.fill: parent
                    anchors.margins: Theme.spaceXs
                    contentHeight: snapshotItemsColumn.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded; width: 5 }

                    Column {
                        id: snapshotItemsColumn
                        width: parent.width - Theme.spaceSm
                        spacing: 1

                        Repeater {
                            model: root.filteredSnapshotItems
                            Rectangle {
                                required property var modelData
                                readonly property bool chosen: root.selectionContains(modelData.path)
                                width: parent.width
                                height: 34
                                radius: Theme.styledRadius(8, Theme.radiusSmall)
                                color: chosen ? Theme.accentSoft
                                    : itemHover.hovered || activeFocus ? Theme.surfaceHover : "transparent"
                                border.width: activeFocus ? 2 : 0
                                border.color: Theme.accentBorder
                                activeFocusOnTab: true
                                Accessible.role: Accessible.CheckBox
                                Accessible.name: (modelData.type === "dir" ? "Folder " : "File ")
                                    + modelData.path
                                Accessible.checked: chosen
                                Accessible.onToggleAction: root.toggleRestoreSelection(modelData.path)

                                Text {
                                    anchors.left: parent.left
                                    anchors.leftMargin: Theme.spaceSm
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: modelData.type === "dir" ? "▸" : modelData.type === "symlink" ? "↗" : "·"
                                    color: chosen ? Theme.accent : Theme.textMuted
                                    font.family: Theme.monoFamily
                                    font.weight: Theme.strongWeight
                                    font.pixelSize: Theme.fontSize(10)
                                }
                                Text {
                                    anchors.left: parent.left
                                    anchors.leftMargin: Theme.spaceXl
                                    anchors.right: selectionMark.left
                                    anchors.rightMargin: Theme.spaceSm
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: modelData.path
                                    color: Theme.text
                                    font.family: Theme.monoFamily
                                    font.weight: Theme.bodyWeight
                                    font.pixelSize: Theme.fontSize(9)
                                    elide: Text.ElideMiddle
                                }
                                Text {
                                    id: selectionMark
                                    anchors.right: parent.right
                                    anchors.rightMargin: Theme.spaceSm
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: chosen ? "selected" : ""
                                    color: Theme.accent
                                    font.family: Theme.fontFamily
                                    font.weight: Theme.strongWeight
                                    font.pixelSize: Theme.fontSize(8)
                                }
                                HoverHandler { id: itemHover }
                                TapHandler { onTapped: root.toggleRestoreSelection(modelData.path) }
                                Keys.onPressed: function(event) {
                                    if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter
                                            || event.key === Qt.Key_Space) {
                                        root.toggleRestoreSelection(modelData.path);
                                        event.accepted = true;
                                    }
                                }
                            }
                        }

                        EmptyState {
                            width: parent.width
                            height: 80
                            visible: root.controller.contentLoading
                                || (!root.controller.contentLoading
                                    && root.filteredSnapshotItems.length === 0)
                            text: root.controller.contentLoading ? "Reading snapshot contents…"
                                : root.snapshotQuery.length > 0 ? "No paths match this filter."
                                : "This snapshot contains no browsable paths."
                        }
                    }
                }
            }

            FeedbackText {
                width: parent.width
                visible: root.controller.snapshotItems.length > 500
                    && root.snapshotQuery.trim().length === 0
                tone: "warning"
                text: "Showing the first 500 paths. Filter by folder or filename to narrow the list."
            }

            Column {
                width: parent.width
                spacing: Theme.spaceXs
                Text {
                    text: "DESTINATION"
                    color: Theme.textMuted
                    font.family: Theme.fontFamily
                    font.weight: Theme.bodyWeight
                    font.pixelSize: Theme.fontSize(8)
                }
                Row {
                    width: parent.width
                    spacing: Theme.spaceSm
                    ChoiceButton {
                        width: (parent.width - Theme.spaceSm) / 2
                        label: "Original home locations"
                        detail: "$HOME/…"
                        selected: root.restoreDestination === "home"
                        onChosen: root.restoreDestination = "home"
                    }
                    ChoiceButton {
                        width: (parent.width - Theme.spaceSm) / 2
                        label: "Another root"
                        detail: "ROOT/…"
                        selected: root.restoreDestination === "alternate"
                        onChosen: root.restoreDestination = "alternate"
                    }
                }
                FormField {
                    id: alternateRootField
                    width: parent.width
                    visible: root.restoreDestination === "alternate"
                    label: "EXISTING RESTORE ROOT"
                    placeholder: "~/recovery-review or /mnt/recovery"
                    inputMethodHints: Qt.ImhNoAutoUppercase
                }
            }

            Column {
                width: parent.width
                spacing: Theme.spaceXs
                Text {
                    text: "IF A DESTINATION ALREADY EXISTS"
                    color: Theme.textMuted
                    font.family: Theme.fontFamily
                    font.weight: Theme.bodyWeight
                    font.pixelSize: Theme.fontSize(8)
                }
                Row {
                    width: parent.width
                    spacing: Theme.spaceSm
                    ChoiceButton {
                        width: (parent.width - Theme.spaceSm * 2) / 3
                        label: "Stop safely"
                        detail: "recommended"
                        selected: root.conflictPolicy === "fail"
                        onChosen: root.conflictPolicy = "fail"
                    }
                    ChoiceButton {
                        width: (parent.width - Theme.spaceSm * 2) / 3
                        label: "Skip collisions"
                        detail: "keep existing"
                        selected: root.conflictPolicy === "skip"
                        onChosen: root.conflictPolicy = "skip"
                    }
                    ChoiceButton {
                        width: (parent.width - Theme.spaceSm * 2) / 3
                        label: "Replace collisions"
                        detail: "destructive"
                        selected: root.conflictPolicy === "replace"
                        onChosen: root.conflictPolicy = "replace"
                    }
                }
            }

            Rectangle {
                width: parent.width
                implicitHeight: restoreReview.implicitHeight + Theme.spaceMd * 2
                radius: Theme.styledRadius(10, Theme.radiusSmall)
                color: root.conflictPolicy === "replace" ? Theme.withAlpha(Theme.danger, "18")
                    : Theme.surfaceHover
                clip: true

                Rectangle {
                    id: restoreProgressFill
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    width: visible ? parent.width * Math.max(0, Math.min(1,
                        Number(root.controller.progress.percentDone || 0))) : 0
                    visible: root.controller.progress.running === true
                        && root.controller.progress.operation === "restore"
                    color: Theme.withAlpha(Theme.accent, "28")
                    Behavior on width {
                        NumberAnimation { duration: Theme.animationFast }
                    }
                }

                Column {
                    id: restoreReview
                    anchors.left: parent.left
                    anchors.right: restoreConfirm.left
                    anchors.margins: Theme.spaceMd
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Theme.spaceXs

                    Text {
                        width: parent.width
                        text: (root.restoreFullSnapshot ? "Full snapshot"
                            : root.restoreSelections.length + " exact selection"
                                + (root.restoreSelections.length === 1 ? "" : "s"))
                            + " → " + (root.restoreDestination === "home"
                                ? "$HOME" : (alternateRootField.text.trim()
                                    || "choose another root"))
                            + "\nCollision policy: " + root.conflictPolicy
                        color: Theme.textMuted
                        font.family: Theme.fontFamily
                        font.weight: Theme.bodyWeight
                        font.pixelSize: Theme.fontSize(9)
                        wrapMode: Text.Wrap
                    }

                    Column {
                        width: parent.width
                        spacing: 3
                        visible: root.controller.progress.running === true
                            && root.controller.progress.operation === "restore"

                        Item {
                            width: parent.width
                            height: Math.max(restorePhase.implicitHeight,
                                restorePercent.implicitHeight)
                            Text {
                                id: restorePhase
                                anchors.left: parent.left
                                anchors.verticalCenter: parent.verticalCenter
                                text: root.controller.progress.phase === "placing"
                                    ? "Placing restored files" : "Downloading snapshot"
                                color: Theme.text
                                font.family: Theme.fontFamily
                                font.weight: Theme.strongWeight
                                font.pixelSize: Theme.fontSize(9)
                            }
                            Text {
                                id: restorePercent
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                text: Math.round(Number(
                                    root.controller.progress.percentDone || 0) * 100) + "%"
                                color: Theme.accent
                                font.family: Theme.monoFamily
                                font.weight: Theme.strongWeight
                                font.pixelSize: Theme.fontSize(8)
                            }
                        }

                        Text {
                            width: parent.width
                            text: Number(root.controller.progress.totalFiles || 0) > 0
                                ? Number(root.controller.progress.filesDone || 0) + " / "
                                    + Number(root.controller.progress.totalFiles) + " items · "
                                    + root.formatBytes(root.controller.progress.bytesDone) + " / "
                                    + root.formatBytes(root.controller.progress.totalBytes)
                                    + (root.controller.progress.secondsRemaining !== null
                                        ? " · about " + Math.max(1, Math.ceil(Number(
                                            root.controller.progress.secondsRemaining) / 60))
                                            + " min remaining" : "")
                                : "Preparing the private restore staging area…"
                            color: Theme.textMuted
                            font.family: Theme.monoFamily
                            font.weight: Theme.bodyWeight
                            font.pixelSize: Theme.fontSize(8)
                            elide: Text.ElideRight
                        }
                    }
                }
                ConfirmationAction {
                    id: restoreConfirm
                    anchors.right: parent.right
                    anchors.rightMargin: Theme.spaceMd
                    anchors.verticalCenter: parent.verticalCenter
                    label: root.controller.activeOperation === "restore" ? "restoring…"
                        : root.restoreFullSnapshot ? "restore full" : "restore selection"
                    confirmationLabel: "confirm restore"
                    available: !root.controller.busy
                        && (root.restoreFullSnapshot || root.restoreSelections.length > 0)
                        && (root.restoreDestination === "home"
                            || alternateRootField.text.trim().length > 0)
                    unavailableReason: !root.restoreFullSnapshot
                            && root.restoreSelections.length === 0
                        ? "Select at least one file or folder."
                        : "Choose an existing destination root."
                    armedTextColor: root.conflictPolicy === "replace" ? Theme.danger : Theme.accent
                    onConfirmed: root.submitRestore()
                }
            }
        }
    }

    SettingsCard {
        width: parent.width
        visible: root.controller.configured
        title: "Repository actions"
        description: "Back up every currently available source, verify repository structure, or disconnect only this computer. Remote snapshots and recovery records survive a disconnect."

        Row {
            width: parent.width
            spacing: Theme.spaceSm
            ChoiceButton {
                label: root.controller.activeOperation === "backup" ? "Backing up…" : "Back up now"
                available: !root.controller.busy && root.controller.availableSourceCount > 0
                unavailableReason: root.controller.availableSourceCount === 0
                    ? "Select at least one available source first." : "Another operation is running."
                onChosen: root.controller.runBackup()
            }
            ChoiceButton {
                label: root.controller.activeOperation === "check" ? "Checking…" : "Check repository"
                available: !root.controller.busy
                onChosen: root.controller.checkRepository()
            }
            ConfirmationAction {
                anchors.verticalCenter: parent.verticalCenter
                label: "disconnect"
                confirmationLabel: "disconnect?"
                available: !root.controller.busy
                onConfirmed: root.controller.disconnect()
            }
        }
    }

    FeedbackText {
        width: parent.width
        text: root.formError.length > 0 ? root.formError
            : root.controller.error.length > 0 ? root.controller.error
            : root.controller.feedback
        tone: root.formError.length > 0 || root.controller.error.length > 0
            ? "error" : "success"
    }
}
