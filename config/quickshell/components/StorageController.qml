import QtQuick

Item {
    id: root

    property var volumes: []
    property var phones: []
    property bool available: false
    property bool mtpAvailable: false
    property string mtpError: ""
    property bool automount: true
    property string busyDevice: ""
    property string error: ""
    property string message: ""
    property var previousVolumes: []
    property bool inventoryLoaded: false
    property string actionDevice: ""
    property string actionKind: ""
    property string expectedRemovalDevice: ""
    property string expectedRemovalParent: ""
    property string handledDisappearanceDevice: ""
    property string phoneBusyId: ""
    property string phoneActionId: ""
    property string handledPhoneDisappearanceId: ""
    property var previousPhones: []
    property bool phoneInventoryLoaded: false
    readonly property int count: volumes.length + phones.length

    signal volumeAdded(var volume)
    signal unlockSucceeded(string device)
    signal unlockFailed(string device)

    function refresh() {
        if (!statusCommand.running)
            statusCommand.execute(["status"]);
    }

    function setAutomount(enabled) {
        if (preferenceCommand.running)
            return;
        root.error = "";
        root.message = "";
        preferenceCommand.execute(["automount", enabled ? "on" : "off"]);
    }

    function open(volume) {
        if (actionCommand.running || phoneCommand.running)
            return;
        root.error = "";
        root.message = "";
        root.busyDevice = String(volume.device || "");
        root.actionDevice = root.busyDevice;
        root.actionKind = "open";
        root.handledDisappearanceDevice = "";
        actionCommand.execute(["open", root.busyDevice]);
    }

    function unlock(volume, passphrase) {
        if (actionCommand.running || phoneCommand.running || passphrase.length === 0)
            return;
        root.error = "";
        root.message = "";
        root.busyDevice = String(volume.device || "");
        root.actionDevice = root.busyDevice;
        root.actionKind = "unlock";
        root.handledDisappearanceDevice = "";
        actionCommand.execute(["unlock", root.busyDevice, "--open"], passphrase + "\n");
    }

    function eject(volume) {
        if (actionCommand.running || phoneCommand.running)
            return;
        root.error = "";
        root.message = "";
        root.busyDevice = String(volume.device || "");
        root.actionDevice = root.busyDevice;
        root.actionKind = "eject";
        root.expectedRemovalDevice = root.busyDevice;
        root.expectedRemovalParent = String(volume.parentDevice || root.busyDevice);
        root.handledDisappearanceDevice = "";
        actionCommand.execute(["eject", root.busyDevice]);
    }

    function openPhone(phone) {
        if (actionCommand.running || phoneCommand.running)
            return;
        root.error = "";
        root.message = "";
        root.phoneBusyId = String(phone.id || "");
        root.phoneActionId = root.phoneBusyId;
        root.handledPhoneDisappearanceId = "";
        phoneCommand.execute(["open-phone", root.phoneBusyId]);
    }

    function containsDevice(volumesValue, device) {
        for (let index = 0; index < volumesValue.length; ++index) {
            if (String(volumesValue[index].device || "") === device)
                return true;
        }
        return false;
    }

    function containsPhone(phonesValue, identifier) {
        for (let index = 0; index < phonesValue.length; ++index) {
            if (String(phonesValue[index].id || "") === identifier)
                return true;
        }
        return false;
    }

    function reconcileVolumes(nextVolumes) {
        if (!root.inventoryLoaded) {
            root.previousVolumes = nextVolumes;
            root.inventoryLoaded = true;
            return;
        }
        for (let added = 0; added < nextVolumes.length; ++added) {
            if (!root.containsDevice(root.previousVolumes, String(nextVolumes[added].device || "")))
                root.volumeAdded(nextVolumes[added]);
        }
        for (let index = 0; index < root.previousVolumes.length; ++index) {
            const previous = root.previousVolumes[index];
            const device = String(previous.device || "");
            if (root.containsDevice(nextVolumes, device))
                continue;
            if (device === root.expectedRemovalDevice
                    || String(previous.parentDevice || device) === root.expectedRemovalParent) {
                root.message = "The drive is safe to remove.";
                root.error = "";
            } else if (device === root.actionDevice) {
                root.busyDevice = "";
                root.handledDisappearanceDevice = device;
                root.message = "";
                root.error = "“" + String(previous.name || "The drive")
                    + "” disconnected before Cozy could "
                    + (root.actionKind === "open" ? "open it."
                        : root.actionKind === "unlock" ? "unlock it."
                        : "finish safely removing it.");
            } else {
                root.message = "“" + String(previous.name || "A removable drive")
                    + "” was disconnected.";
                root.error = "";
            }
        }
        root.previousVolumes = nextVolumes;
        let expectedParentPresent = false;
        for (let nextIndex = 0; nextIndex < nextVolumes.length; ++nextIndex) {
            if (String(nextVolumes[nextIndex].parentDevice || "") === root.expectedRemovalParent) {
                expectedParentPresent = true;
                break;
            }
        }
        if (root.expectedRemovalParent.length > 0 && !expectedParentPresent) {
            root.expectedRemovalDevice = "";
            root.expectedRemovalParent = "";
        }
    }

    function reconcilePhones(nextPhones) {
        if (!root.phoneInventoryLoaded) {
            root.previousPhones = nextPhones;
            root.phoneInventoryLoaded = true;
            return;
        }
        for (let index = 0; index < root.previousPhones.length; ++index) {
            const previous = root.previousPhones[index];
            const identifier = String(previous.id || "");
            if (root.containsPhone(nextPhones, identifier))
                continue;
            if (identifier === root.phoneActionId) {
                root.phoneBusyId = "";
                root.handledPhoneDisappearanceId = identifier;
                root.message = "";
                root.error = "“" + String(previous.name || "The phone")
                    + "” disconnected before Cozy could open it.";
            } else {
                root.message = "“" + String(previous.name || "A phone")
                    + "” was disconnected.";
                root.error = "";
            }
        }
        root.previousPhones = nextPhones;
    }

    HelperCommand {
        id: statusCommand
        helper: "cozy-storage"
        failureMessage: "Could not inspect attached storage."
        onSucceeded: function(value) {
            root.available = Boolean(value.available);
            root.mtpAvailable = Boolean(value.mtpAvailable);
            root.mtpError = String(value.mtpError || "");
            root.automount = value.automount !== false;
            const nextVolumes = Array.isArray(value.volumes) ? value.volumes : [];
            const nextPhones = Array.isArray(value.phones) ? value.phones : [];
            root.reconcileVolumes(nextVolumes);
            root.reconcilePhones(nextPhones);
            root.volumes = nextVolumes;
            root.phones = nextPhones;
        }
        onFailed: function(message) {
            root.available = false;
            root.error = message;
        }
    }

    HelperCommand {
        id: preferenceCommand
        helper: "cozy-storage"
        failureMessage: "Could not save the automatic-mount preference."
        onSucceeded: function(value) {
            root.automount = value.automount !== false;
            root.message = root.automount
                ? "New USB drives and SD cards will mount automatically."
                : "New removable media will wait for you to open it.";
        }
        onFailed: function(message) { root.error = message; }
    }

    HelperCommand {
        id: phoneCommand
        helper: "cozy-storage"
        failureMessage: "The phone could not be opened."
        onSucceeded: function(value) {
            root.message = value.opened
                ? "Opened the phone in Thunar." : "The phone is ready.";
            root.error = "";
            root.phoneBusyId = "";
            root.phoneActionId = "";
            root.handledPhoneDisappearanceId = "";
            refreshDelay.restart();
        }
        onFailed: function(message) {
            root.phoneBusyId = "";
            if (root.handledPhoneDisappearanceId !== root.phoneActionId)
                root.error = message;
            root.phoneActionId = "";
            root.handledPhoneDisappearanceId = "";
            root.refresh();
        }
    }

    HelperCommand {
        id: actionCommand
        helper: "cozy-storage"
        stdinEnabled: true
        failureMessage: "The storage operation failed."
        onSucceeded: function(value) {
            const completedDevice = root.actionDevice;
            const completedKind = root.actionKind;
            if (value.warning) {
                root.error = String(value.warning);
                root.message = "";
            } else {
                root.error = "";
                root.message = value.safeToRemove
                    ? "The drive is safe to remove."
                    : value.opened ? "Opened the drive in your file manager."
                    : value.unlocked ? "The drive is unlocked and ready."
                    : "The drive is ready.";
            }
            root.busyDevice = "";
            root.actionDevice = "";
            root.actionKind = "";
            root.handledDisappearanceDevice = "";
            if (completedKind === "unlock")
                root.unlockSucceeded(completedDevice);
            refreshDelay.restart();
        }
        onFailed: function(message) {
            const failedDevice = root.actionDevice;
            const failedKind = root.actionKind;
            root.busyDevice = "";
            if (root.handledDisappearanceDevice !== root.actionDevice)
                root.error = message;
            root.expectedRemovalDevice = "";
            root.expectedRemovalParent = "";
            root.actionDevice = "";
            root.actionKind = "";
            root.handledDisappearanceDevice = "";
            if (failedKind === "unlock")
                root.unlockFailed(failedDevice);
            root.refresh();
        }
    }

    Timer {
        id: refreshDelay
        interval: 500
        onTriggered: root.refresh()
    }

    Timer {
        interval: 3000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }
}
