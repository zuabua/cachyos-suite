import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io
import Quickshell.Networking

Item {
    id: root

    readonly property var wifiDevice: findWifiDevice()
    readonly property var wifiNetwork: findConnectedWifiNetwork()
    readonly property bool wifiPresent: Networking.backend === NetworkBackendType.NetworkManager
        && wifiDevice !== null
    readonly property bool wifiAvailable: wifiPresent && Networking.wifiHardwareEnabled
    readonly property bool wifiEnabled: wifiAvailable && Networking.wifiEnabled
    readonly property bool wifiConnected: wifiEnabled && wifiNetwork !== null
    readonly property int wifiStrength: wifiConnected
        ? Math.max(0, Math.min(100, Math.round(wifiNetwork.signalStrength * 100))) : 0

    readonly property var bluetoothAdapter: Bluetooth.defaultAdapter
    readonly property bool bluetoothAvailable: bluetoothAdapter !== null
    readonly property bool bluetoothEnabled: bluetoothAvailable && bluetoothAdapter.enabled
    readonly property int connectedBluetoothDevices: Bluetooth.devices.values.filter(function(device) {
        return device.connected;
    }).length

    property bool brightnessAvailable: false
    property real brightness: 0
    property bool externalBrightnessToolAvailable: false
    property var externalBrightnessMonitors: []
    property string externalBrightnessError: ""
    property string externalBrightnessMessage: ""
    property string externalBrightnessBusyBus: ""
    readonly property string helperRoot: {
        const projectRoot = Quickshell.env("COZY_PROJECT_ROOT") || "";
        return projectRoot.length > 0
            ? projectRoot + "/bin"
            : Quickshell.env("HOME") + "/.local/bin";
    }
    readonly property string brightnessHelperPath: helperRoot + "/cozy-brightness"

    function findWifiDevice() {
        const devices = Networking.devices.values;
        for (let index = 0; index < devices.length; ++index) {
            if (devices[index].type === DeviceType.Wifi)
                return devices[index];
        }
        return null;
    }

    function findConnectedWifiNetwork() {
        if (root.wifiDevice === null)
            return null;
        const networks = root.wifiDevice.networks.values;
        for (let index = 0; index < networks.length; ++index) {
            if (networks[index].connected)
                return networks[index];
        }
        return null;
    }

    function wifiDetail() {
        if (!root.wifiPresent)
            return "Unavailable";
        if (!Networking.wifiHardwareEnabled)
            return "Blocked";
        if (!Networking.wifiEnabled)
            return "Off";
        if (root.wifiNetwork === null)
            return "Not connected";
        return root.wifiNetwork.name;
    }

    function bluetoothDetail() {
        if (!root.bluetoothAvailable)
            return "Unavailable";
        if (!root.bluetoothEnabled)
            return "Off";
        if (root.connectedBluetoothDevices === 1)
            return "1 connected";
        if (root.connectedBluetoothDevices > 1)
            return root.connectedBluetoothDevices + " connected";
        return "On";
    }

    function updateBrightness(output) {
        const match = output.match(/,(\d+)%,/);
        root.brightnessAvailable = match !== null;
        if (match !== null)
            root.brightness = Number(match[1]) / 100;
    }

    function refreshBrightness() {
        if (!brightnessQuery.running)
            brightnessQuery.exec(["brightnessctl", "-m", "info"]);
    }

    function readExternalBrightness(value) {
        root.externalBrightnessToolAvailable = value.tool_available === true;
        root.externalBrightnessMonitors = Array.isArray(value.monitors)
            ? value.monitors.slice() : [];
        root.externalBrightnessError = String(value.error || "");
    }

    function refreshExternalBrightness() {
        if (!externalBrightnessQuery.running && !externalBrightnessSet.running)
            externalBrightnessQuery.exec([root.brightnessHelperPath, "status"]);
    }

    function setExternalBrightness(bus, fingerprint, value) {
        const normalizedBus = String(bus || "");
        const normalizedFingerprint = String(fingerprint || "");
        if (externalBrightnessSet.running || !/^\d{1,4}$/.test(normalizedBus)
                || !/^[0-9a-f]{16}$/.test(normalizedFingerprint))
            return;
        root.externalBrightnessBusyBus = normalizedBus;
        root.externalBrightnessError = "";
        root.externalBrightnessMessage = "";
        externalBrightnessSet.exec([
            root.brightnessHelperPath, "set", normalizedBus, normalizedFingerprint,
            String(Math.max(1, Math.min(100, Math.round(value * 100))))
        ]);
    }

    function setBrightness(value) {
        root.brightness = Math.max(0.01, Math.min(1, value));
        brightnessWriteTimer.restart();
    }

    Process {
        id: brightnessQuery
        command: ["brightnessctl", "-m", "info"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: root.updateBrightness(text)
        }
        onExited: function(exitCode) {
            if (exitCode !== 0)
                root.brightnessAvailable = false;
        }
    }

    Process {
        id: brightnessSet
        onExited: root.refreshBrightness()
    }

    Process {
        id: externalBrightnessQuery
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.readExternalBrightness(JSON.parse(text || "{}")); }
                catch (exception) { root.externalBrightnessError = "External brightness information was unreadable."; }
            }
        }
        stderr: StdioCollector {
            onStreamFinished: {
                const message = text.trim().replace(/^cozy-brightness:\s*/, "");
                if (message.length > 0)
                    root.externalBrightnessError = message;
            }
        }
        onExited: function(exitCode) {
            if (exitCode !== 0 && root.externalBrightnessError.length === 0)
                root.externalBrightnessError = "Could not inspect external monitors.";
        }
    }

    Process {
        id: externalBrightnessSet
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const value = JSON.parse(text || "{}");
                    const updated = value.updated || {};
                    root.externalBrightnessMessage = "Adjusted “" + String(updated.name || "external monitor") + "”.";
                } catch (exception) {}
            }
        }
        stderr: StdioCollector {
            onStreamFinished: {
                const message = text.trim().replace(/^cozy-brightness:\s*/, "");
                if (message.length > 0)
                    root.externalBrightnessError = message;
            }
        }
        onExited: function(exitCode) {
            root.externalBrightnessBusyBus = "";
            if (exitCode !== 0 && root.externalBrightnessError.length === 0)
                root.externalBrightnessError = "Could not change external brightness.";
            root.refreshExternalBrightness();
        }
    }

    Timer {
        interval: 15000
        running: true
        repeat: true
        onTriggered: root.refreshBrightness()
    }

    Timer {
        interval: 60000
        running: true
        repeat: true
        onTriggered: root.refreshExternalBrightness()
    }

    Timer {
        id: brightnessWriteTimer
        interval: 80
        onTriggered: brightnessSet.exec([
            "brightnessctl",
            "set",
            Math.max(1, Math.round(root.brightness * 100)) + "%"
        ])
    }

    Component.onCompleted: root.refreshExternalBrightness()
}
