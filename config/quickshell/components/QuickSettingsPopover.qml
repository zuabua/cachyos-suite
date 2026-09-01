pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import "../theme"

PopupWindow {
    id: root

    signal settingsRequested()

    required property Item anchorItem
    required property var modeController
    required property var themeController
    required property var windowRulesController
    required property var statusController
    required property var wifiController
    required property var storageController

    readonly property var wifiDevice: statusController.wifiDevice
    readonly property var wifiNetwork: statusController.wifiNetwork
    readonly property bool wifiAvailable: statusController.wifiAvailable
    readonly property var bluetoothAdapter: statusController.bluetoothAdapter
    readonly property bool bluetoothAvailable: statusController.bluetoothAvailable
    readonly property int connectedBluetoothDevices: statusController.connectedBluetoothDevices
    readonly property bool brightnessAvailable: statusController.brightnessAvailable
    readonly property real brightness: statusController.brightness
    readonly property var externalBrightnessMonitors: statusController.externalBrightnessMonitors
    readonly property bool externalBrightnessToolAvailable: statusController.externalBrightnessToolAvailable
    property string page: "main"
    property var passwordNetwork: null
    property var enterpriseNetwork: null
    property string wifiError: ""
    property bool savedNetworksExpanded: false
    property string pendingForgetUuid: ""
    property string bluetoothError: ""
    property string bluetoothMessage: ""
    property var pendingBluetoothDevice: null
    property string pendingBluetoothAction: ""
    property string pendingBluetoothAddress: ""
    property string pendingBluetoothName: ""
    property bool pairedDevicesExpanded: false
    property string pendingBluetoothForgetAddress: ""
    property string bluetoothPromptType: ""
    property string bluetoothPromptValue: ""
    property string bluetoothPairOutput: ""
    property bool bluetoothPairDismissed: false
    property string bluetoothPairName: ""
    property int bluetoothPairRemaining: 0
    property int bluetoothPairStateChecks: 0
    property var bluetoothDeviceOrder: []
    property bool bluetoothConnectionWasObserved: false
    property string sessionAction: ""
    property string sessionError: ""
    property var storagePasswordVolume: null

    readonly property var wifiNetworks: sortedWifiNetworks()
    readonly property string wifiFeedback: wifiError.length > 0
        ? wifiError : wifiController.error
    readonly property string wifiNotice: wifiFeedback.length > 0
        ? wifiFeedback : wifiController.message
    readonly property var bluetoothDevices: sortedBluetoothDevices()
    readonly property var pairedBluetoothDevices: bluetoothDevices.filter(function(device) {
        return device.paired;
    })

    onBluetoothDevicesChanged: {
        root.rememberBluetoothDeviceOrder();
        Qt.callLater(root.reconcileBluetoothOperation);
    }
    onBluetoothAdapterChanged: {
        if (root.bluetoothAdapter === null && root.pendingBluetoothAction.length > 0)
            root.cancelVanishedBluetoothOperation("The Bluetooth adapter disconnected during the operation.");
        else if (root.bluetoothAdapter !== null && root.page === "bluetooth"
                && root.bluetoothAdapter.enabled) {
            root.bluetoothAdapter.pairable = true;
            root.bluetoothAdapter.discovering = true;
        }
    }

    function findWifiDevice() {
        const devices = Networking.devices.values;
        for (let index = 0; index < devices.length; index++) {
            if (devices[index].type === DeviceType.Wifi)
                return devices[index];
        }
        return null;
    }

    function findConnectedWifiNetwork() {
        if (root.wifiDevice === null)
            return null;
        const networks = root.wifiDevice.networks.values;
        for (let index = 0; index < networks.length; index++) {
            if (networks[index].connected)
                return networks[index];
        }
        return null;
    }

    function wifiDetail() {
        return root.statusController.wifiDetail();
    }

    function sortedWifiNetworks() {
        if (root.wifiDevice === null)
            return [];
        const networks = root.wifiDevice.networks.values.slice();
        networks.sort(function(left, right) {
            if (left.connected !== right.connected)
                return left.connected ? -1 : 1;
            if (left.signalStrength !== right.signalStrength)
                return right.signalStrength - left.signalStrength;
            return left.name.localeCompare(right.name);
        });
        return networks;
    }

    function openWifiPage() {
        root.page = "wifi";
        root.wifiError = "";
        root.wifiController.message = "";
        if (root.wifiDevice !== null)
            root.wifiDevice.scannerEnabled = true;
        root.wifiController.refresh();
    }

    function closeWifiPage() {
        if (root.wifiDevice !== null)
            root.wifiDevice.scannerEnabled = false;
        root.passwordNetwork = null;
        passwordInput.text = "";
        root.wifiError = "";
        root.pendingForgetUuid = "";
        root.page = "main";
    }

    function openEnterprisePage(network) {
        root.passwordNetwork = null;
        passwordInput.text = "";
        root.enterpriseNetwork = network;
        enterpriseWifiPage.reset(network,
            network.security === WifiSecurityType.Wpa3SuiteB192 ? "suite-b-192" : "wpa-eap");
        root.page = "enterprise";
    }

    function closeEnterprisePage() {
        enterpriseWifiPage.cancel();
        root.enterpriseNetwork = null;
        root.page = "wifi";
        if (root.wifiDevice !== null)
            root.wifiDevice.scannerEnabled = true;
    }

    function networkUsesPsk(network) {
        return network.security === WifiSecurityType.Sae
            || network.security === WifiSecurityType.Wpa2Psk
            || network.security === WifiSecurityType.WpaPsk
            || network.security === WifiSecurityType.StaticWep;
    }

    function networkUsesEnterprise(network) {
        return network.security === WifiSecurityType.Wpa3SuiteB192
            || network.security === WifiSecurityType.Wpa2Eap
            || network.security === WifiSecurityType.WpaEap;
    }

    function wifiPasswordValid() {
        if (root.passwordNetwork === null)
            return false;
        const minimumLength = root.passwordNetwork.security === WifiSecurityType.StaticWep ? 5 : 8;
        return passwordInput.text.length >= minimumLength;
    }

    function activateNetwork(network) {
        root.wifiError = "";
        root.wifiController.message = "";
        if (network.connected) {
            network.disconnect();
        } else if (network.known
                || network.security === WifiSecurityType.Open
                || network.security === WifiSecurityType.Owe) {
            network.connect();
        } else if (root.networkUsesPsk(network)) {
            root.passwordNetwork = network;
            passwordInput.text = "";
            passwordInput.forceActiveFocus();
        } else if (root.networkUsesEnterprise(network)) {
            root.openEnterprisePage(network);
        } else {
            root.wifiError = "This network uses an unsupported authentication method.";
        }
    }

    function submitWifiPassword() {
        if (!root.wifiPasswordValid())
            return;
        const network = root.passwordNetwork;
        const password = passwordInput.text;
        root.passwordNetwork = null;
        passwordInput.text = "";
        network.connectWithPsk(password);
    }

    function friendlyWifiFailure(network, reason) {
        const name = network !== null ? network.name : "this network";
        if (reason === ConnectionFailReason.NoSecrets)
            return "The saved password for “" + name + "” is missing or was rejected. Forget it below, then reconnect with the new password.";
        if (reason === ConnectionFailReason.WifiAuthTimeout)
            return "Authentication with “" + name + "” timed out. Check the password and signal, then try again.";
        if (reason === ConnectionFailReason.WifiNetworkLost)
            return "“" + name + "” went out of range while connecting.";
        if (reason === ConnectionFailReason.WifiClientDisconnected)
            return "“" + name + "” ended the connection before it completed.";
        if (reason === ConnectionFailReason.WifiClientFailed)
            return "The Wi-Fi device could not complete the connection to “" + name + "”.";
        return "Could not connect to “" + name + "”. Try again or forget its saved profile.";
    }

    function requestForget(profile) {
        const uuid = String(profile.uuid || "");
        if (root.pendingForgetUuid !== uuid) {
            root.pendingForgetUuid = uuid;
            forgetConfirmationTimer.restart();
            return;
        }
        forgetConfirmationTimer.stop();
        root.pendingForgetUuid = "";
        root.wifiController.forget(uuid);
    }

    function bluetoothDetail() {
        return root.statusController.bluetoothDetail();
    }

    function sortedBluetoothDevices() {
        if (root.bluetoothAdapter === null)
            return [];
        const devices = root.bluetoothAdapter.devices.values.slice();
        const order = root.bluetoothDeviceOrder;
        devices.sort(function(left, right) {
            const leftKey = root.bluetoothDeviceKey(left);
            const rightKey = root.bluetoothDeviceKey(right);
            const leftIndex = order.indexOf(leftKey);
            const rightIndex = order.indexOf(rightKey);
            if (leftIndex >= 0 && rightIndex >= 0)
                return leftIndex - rightIndex;
            if (leftIndex >= 0)
                return -1;
            if (rightIndex >= 0)
                return 1;
            return root.bluetoothDeviceName(left).localeCompare(root.bluetoothDeviceName(right));
        });
        return devices;
    }

    function bluetoothDeviceKey(device) {
        return String(device.address || root.bluetoothDeviceName(device));
    }

    function bluetoothDeviceName(device) {
        return device.name.length > 0 ? device.name
            : device.deviceName.length > 0 ? device.deviceName : String(device.address || "device");
    }

    function rememberBluetoothDeviceOrder() {
        if (root.bluetoothAdapter === null)
            return;
        const additions = root.bluetoothAdapter.devices.values.slice().filter(function(device) {
            return !root.bluetoothDeviceOrder.includes(root.bluetoothDeviceKey(device));
        });
        if (additions.length === 0)
            return;
        additions.sort(function(left, right) {
            return root.bluetoothDeviceName(left).localeCompare(root.bluetoothDeviceName(right));
        });
        root.bluetoothDeviceOrder = root.bluetoothDeviceOrder.concat(additions.map(function(device) {
            return root.bluetoothDeviceKey(device);
        }));
    }

    function bluetoothDeviceByAddress(address) {
        if (root.bluetoothAdapter === null)
            return null;
        const devices = root.bluetoothAdapter.devices.values;
        for (let index = 0; index < devices.length; ++index) {
            if (String(devices[index].address || "") === address)
                return devices[index];
        }
        return null;
    }

    function bluetoothOperationLabel(device) {
        if (String(device.address || "") !== root.pendingBluetoothAddress)
            return "";
        if (root.pendingBluetoothAction === "pair")
            return "Pairing…";
        if (root.pendingBluetoothAction === "pair-connect"
                || root.pendingBluetoothAction === "connect")
            return device.connected ? "Verifying connection…" : "Connecting…";
        if (root.pendingBluetoothAction === "disconnect")
            return "Disconnecting…";
        return "";
    }

    function openBluetoothPage() {
        root.page = "bluetooth";
        root.bluetoothError = "";
        root.bluetoothMessage = "";
        root.bluetoothDeviceOrder = [];
        root.rememberBluetoothDeviceOrder();
        if (root.bluetoothAdapter !== null && root.bluetoothAdapter.enabled) {
            root.bluetoothAdapter.pairable = true;
            root.bluetoothAdapter.discovering = true;
        }
    }

    function closeBluetoothPage() {
        if (root.bluetoothAdapter !== null) {
            root.bluetoothAdapter.discovering = false;
            root.bluetoothAdapter.pairable = false;
        }
        bluetoothOperationTimer.stop();
        bluetoothConnectionVerifyTimer.stop();
        bluetoothPairTimeoutTimer.stop();
        bluetoothPairStateVerifyTimer.stop();
        bluetoothForgetConfirmationTimer.stop();
        if (bluetoothPairProcess.running) {
            root.bluetoothPairDismissed = true;
            bluetoothPairProcess.signal(2);
        }
        root.pendingBluetoothDevice = null;
        root.pendingBluetoothAction = "";
        root.pendingBluetoothAddress = "";
        root.pendingBluetoothName = "";
        root.pendingBluetoothForgetAddress = "";
        root.bluetoothPromptType = "";
        root.bluetoothPromptValue = "";
        root.bluetoothPairRemaining = 0;
        root.bluetoothPairStateChecks = 0;
        root.bluetoothConnectionWasObserved = false;
        root.bluetoothError = "";
        root.bluetoothMessage = "";
        root.page = "main";
    }

    function activateBluetoothDevice(device) {
        root.bluetoothError = "";
        root.bluetoothMessage = "";
        if (root.bluetoothAdapter === null || !root.bluetoothAdapter.enabled) {
            root.bluetoothError = "Turn on the Bluetooth adapter before using this device.";
            return;
        }
        if (device.blocked) {
            root.bluetoothError = "This device is blocked in BlueZ and cannot connect.";
            return;
        }
        root.pendingBluetoothDevice = device;
        root.pendingBluetoothAddress = String(device.address || "");
        root.pendingBluetoothName = device.name.length > 0
            ? device.name : device.deviceName.length > 0 ? device.deviceName : device.address;
        if (device.connected) {
            root.pendingBluetoothAction = "disconnect";
            device.disconnect();
        } else if (device.paired) {
            root.pendingBluetoothAction = "connect";
            root.trustAndConnectBluetoothDevice(root.pendingBluetoothAddress);
        } else {
            root.pendingBluetoothAction = "pair";
            // BlueZ controllers commonly default to Pairable=no. Discovery can
            // still find a headset in that state, but authentication will time
            // out without ever creating a persistent bond.
            root.bluetoothAdapter.pairable = true;
            root.bluetoothPairName = device.name.length > 0
                ? device.name : device.deviceName.length > 0 ? device.deviceName : device.address;
            root.bluetoothPairDismissed = false;
            root.bluetoothConnectionWasObserved = false;
            root.bluetoothPairRemaining = 30;
            root.bluetoothPairOutput = "";
            root.bluetoothPromptType = "";
            root.bluetoothPromptValue = "";
            bluetoothPinInput.text = "";
            bluetoothPairProcess.exec([
                "bluetoothctl", "--agent", "KeyboardDisplay", "--timeout", "45",
                "pair", device.address
            ]);
            bluetoothPairTimeoutTimer.start();
            return;
        }
        root.bluetoothConnectionWasObserved = false;
        bluetoothOperationTimer.restart();
    }

    function trustAndConnectBluetoothDevice(address) {
        const device = root.bluetoothDeviceByAddress(address);
        if (device === null) {
            root.failBluetoothConnection("The paired Bluetooth device disappeared before Cozy could connect to it.");
            return;
        }
        // A bond alone is insufficient once the temporary bluetoothctl agent
        // exits: BlueZ rejects A2DP profile authorization for untrusted devices.
        device.trusted = true;
        Qt.callLater(function() {
            const currentDevice = root.bluetoothDeviceByAddress(address);
            if (currentDevice === null) {
                root.failBluetoothConnection("The paired Bluetooth device disappeared before Cozy could connect to it.");
                return;
            }
            currentDevice.connect();
        });
    }

    function requestBluetoothForget(device) {
        const address = String(device.address || "");
        if (root.pendingBluetoothForgetAddress !== address) {
            root.pendingBluetoothForgetAddress = address;
            bluetoothForgetConfirmationTimer.restart();
            return;
        }
        bluetoothForgetConfirmationTimer.stop();
        root.pendingBluetoothForgetAddress = "";
        root.bluetoothError = "";
        root.bluetoothMessage = "";
        root.pendingBluetoothDevice = device;
        root.pendingBluetoothAddress = address;
        root.pendingBluetoothName = device.name.length > 0
            ? device.name : device.deviceName.length > 0 ? device.deviceName : device.address;
        root.pendingBluetoothAction = "forget";
        device.forget();
        bluetoothOperationTimer.restart();
    }

    function cleanBluetoothOutput(value) {
        return String(value || "").replace(/\x1b\[[0-9;?]*[A-Za-z]/g, "");
    }

    function parseBluetoothPairOutput(value) {
        root.bluetoothPairOutput = root.cleanBluetoothOutput(value);
        const confirmation = root.bluetoothPairOutput.match(/Confirm passkey\s+([0-9]{1,6})/i);
        if (confirmation) {
            root.bluetoothPromptType = "confirm";
            root.bluetoothPromptValue = confirmation[1].padStart(6, "0");
            return;
        }
        if (/Authorize service/i.test(root.bluetoothPairOutput)) {
            root.bluetoothPromptType = "authorize";
            root.bluetoothPromptValue = "";
            return;
        }
        if (/Enter PIN code/i.test(root.bluetoothPairOutput)) {
            root.bluetoothPromptType = "pin";
            root.bluetoothPromptValue = "";
            bluetoothPinInput.forceActiveFocus();
            return;
        }
        if (/Enter passkey/i.test(root.bluetoothPairOutput)) {
            root.bluetoothPromptType = "passkey";
            root.bluetoothPromptValue = "";
            bluetoothPinInput.forceActiveFocus();
            return;
        }
        const displayed = root.bluetoothPairOutput.match(/(?:PIN code|Passkey):\s*([0-9]{1,6})/i);
        if (displayed) {
            root.bluetoothPromptType = "display";
            root.bluetoothPromptValue = displayed[1].padStart(6, "0");
        }
    }

    function respondBluetoothPairing(response) {
        if (!bluetoothPairProcess.running)
            return;
        bluetoothPairProcess.write(String(response) + "\n");
        root.bluetoothPromptType = "waiting";
        root.bluetoothPromptValue = "";
        bluetoothPinInput.text = "";
    }

    function bluetoothPairInputValid() {
        if (root.bluetoothPromptType === "passkey")
            return /^[0-9]{1,6}$/.test(bluetoothPinInput.text);
        return root.bluetoothPromptType !== "pin" || bluetoothPinInput.text.length > 0;
    }

    function cancelBluetoothPairing() {
        if (!bluetoothPairProcess.running)
            return;
        if (root.bluetoothPromptType === "confirm" || root.bluetoothPromptType === "authorize")
            bluetoothPairProcess.write("no\n");
        else
            bluetoothPairProcess.signal(2);
        root.bluetoothPromptType = "waiting";
    }

    function friendlyBluetoothPairError(output) {
        const value = root.cleanBluetoothOutput(output);
        if (/AuthenticationCanceled|Canceled|cancelled/i.test(value))
            return "Pairing was canceled.";
        if (/AuthenticationRejected|rejected/i.test(value))
            return "The device rejected the PIN or passkey.";
        if (/AuthenticationFailed|AuthenticationTimeout|timed out/i.test(value))
            return "Bluetooth authentication failed or timed out. Put the device in pairing mode and try again.";
        if (/not available|not ready|No default controller/i.test(value))
            return "The device or Bluetooth adapter is no longer available.";
        const lines = value.split("\n").map(function(line) { return line.trim(); })
            .filter(function(line) { return line.length > 0; });
        const detail = lines.length > 0 ? lines[lines.length - 1] : "Unknown BlueZ error";
        return "Could not pair the device: " + detail.slice(0, 150);
    }

    function bluetoothOperationProgressed(device) {
        if (String(device.address || "") !== root.pendingBluetoothAddress)
            return;
        root.pendingBluetoothDevice = device;
        const action = root.pendingBluetoothAction;
        if (action === "pair")
            return;
        if (action === "connect" || action === "pair-connect") {
            if (device.connected) {
                root.bluetoothConnectionWasObserved = true;
                bluetoothOperationTimer.stop();
                bluetoothConnectionVerifyTimer.restart();
            } else if (root.bluetoothConnectionWasObserved) {
                root.failBluetoothConnection("“" + root.pendingBluetoothName
                    + "” connected only briefly, then disconnected. Keep the headset in pairing mode, make sure it is not connected to another device, and retry.");
            }
            return;
        }
        const succeeded = action === "disconnect" && !device.connected
            || root.pendingBluetoothAction === "forget" && !device.paired;
        if (succeeded) {
            bluetoothOperationTimer.stop();
            const name = device.name.length > 0 ? device.name : device.deviceName;
            root.pendingBluetoothDevice = null;
            root.pendingBluetoothAction = "";
            root.pendingBluetoothAddress = "";
            root.pendingBluetoothName = "";
            if (action === "forget")
                root.bluetoothMessage = "Removed “" + (name || "paired device") + "”.";
        }
    }

    function failBluetoothConnection(message) {
        bluetoothOperationTimer.stop();
        bluetoothConnectionVerifyTimer.stop();
        root.pendingBluetoothDevice = null;
        root.pendingBluetoothAction = "";
        root.pendingBluetoothAddress = "";
        root.pendingBluetoothName = "";
        root.bluetoothConnectionWasObserved = false;
        root.bluetoothMessage = "";
        root.bluetoothError = message;
    }

    function beginBluetoothPostPairConnection(address, name) {
        const device = root.bluetoothDeviceByAddress(address);
        if (device === null) {
            root.failBluetoothConnection("Paired with “" + name
                + "”, but it disappeared before Cozy could verify the connection.");
            return;
        }
        root.pendingBluetoothDevice = device;
        root.pendingBluetoothAddress = address;
        root.pendingBluetoothName = name;
        root.pendingBluetoothAction = "pair-connect";
        root.bluetoothConnectionWasObserved = false;
        root.bluetoothMessage = "Paired with “" + name + "”. Verifying the connection…";
        bluetoothOperationTimer.restart();
        if (device.connected)
            root.bluetoothOperationProgressed(device);
        else
            root.trustAndConnectBluetoothDevice(address);
    }

    function verifyBluetoothPairState() {
        const device = root.bluetoothDeviceByAddress(root.pendingBluetoothAddress);
        if (device !== null && device.paired) {
            bluetoothPairStateVerifyTimer.stop();
            root.bluetoothPairStateChecks = 0;
            root.beginBluetoothPostPairConnection(root.pendingBluetoothAddress,
                root.pendingBluetoothName);
            return;
        }
        root.bluetoothPairStateChecks -= 1;
        if (root.bluetoothPairStateChecks > 0)
            return;
        bluetoothPairStateVerifyTimer.stop();
        const name = root.pendingBluetoothName || "the device";
        root.pendingBluetoothDevice = null;
        root.pendingBluetoothAction = "";
        root.pendingBluetoothAddress = "";
        root.pendingBluetoothName = "";
        root.bluetoothMessage = "";
        root.bluetoothError = "BlueZ finished the pairing command, but “" + name
            + "” did not remain paired. Put it back in pairing mode and try again.";
    }

    function finishBluetoothConnectionVerification() {
        const device = root.bluetoothDeviceByAddress(root.pendingBluetoothAddress);
        if (device === null || !device.connected) {
            root.failBluetoothConnection("“" + root.pendingBluetoothName
                + "” did not stay connected. Keep the headset awake and retry.");
            return;
        }
        const action = root.pendingBluetoothAction;
        const name = root.pendingBluetoothName || root.bluetoothDeviceName(device);
        bluetoothOperationTimer.stop();
        root.pendingBluetoothDevice = null;
        root.pendingBluetoothAction = "";
        root.pendingBluetoothAddress = "";
        root.pendingBluetoothName = "";
        root.bluetoothConnectionWasObserved = false;
        root.bluetoothError = "";
        root.bluetoothMessage = action === "pair-connect"
            ? "Paired and connected to “" + name + "”."
            : "Connected to “" + name + "”.";
    }

    function bluetoothDevicePresent(address) {
        for (let index = 0; index < root.bluetoothDevices.length; ++index) {
            if (String(root.bluetoothDevices[index].address || "") === address)
                return true;
        }
        return false;
    }

    function cancelVanishedBluetoothOperation(reason) {
        bluetoothOperationTimer.stop();
        bluetoothConnectionVerifyTimer.stop();
        bluetoothPairTimeoutTimer.stop();
        bluetoothPairStateVerifyTimer.stop();
        bluetoothForgetConfirmationTimer.stop();
        if (bluetoothPairProcess.running) {
            root.bluetoothPairDismissed = true;
            bluetoothPairProcess.signal(2);
        }
        root.pendingBluetoothDevice = null;
        root.pendingBluetoothAction = "";
        root.pendingBluetoothAddress = "";
        root.pendingBluetoothName = "";
        root.bluetoothPromptType = "";
        root.bluetoothPromptValue = "";
        root.bluetoothPairRemaining = 0;
        root.bluetoothPairStateChecks = 0;
        root.bluetoothConnectionWasObserved = false;
        bluetoothPinInput.text = "";
        root.bluetoothMessage = "";
        root.bluetoothError = reason;
    }

    function reconcileBluetoothOperation() {
        if (root.pendingBluetoothAction.length === 0
                || root.pendingBluetoothAddress.length === 0
                || root.bluetoothDevicePresent(root.pendingBluetoothAddress))
            return;
        const action = root.pendingBluetoothAction;
        const name = root.pendingBluetoothName || "The Bluetooth device";
        if (action === "forget") {
            bluetoothOperationTimer.stop();
            root.pendingBluetoothDevice = null;
            root.pendingBluetoothAction = "";
            root.pendingBluetoothAddress = "";
            root.pendingBluetoothName = "";
            root.bluetoothError = "";
            root.bluetoothMessage = "Removed “" + name + "”.";
            return;
        }
        root.cancelVanishedBluetoothOperation("“" + name
            + "” disappeared before Cozy could finish "
            + (action === "pair" ? "pairing." : action === "connect"
                || action === "pair-connect"
                ? "connecting." : "disconnecting."));
    }

    function openSessionPage(action) {
        root.sessionAction = action;
        root.sessionError = "";
        root.page = "session";
    }

    function closeSessionPage() {
        root.sessionAction = "";
        root.sessionError = "";
        root.page = "main";
    }

    function sessionActionLabel(action) {
        if (action === "logout")
            return "Log out";
        if (action === "suspend")
            return "Suspend";
        if (action === "reboot")
            return "Restart";
        if (action === "poweroff")
            return "Shut down";
        return "Session";
    }

    function executeSessionAction() {
        if (sessionCommand.running || root.sessionAction.length === 0)
            return;
        root.sessionError = "";
        if (root.sessionAction === "logout")
            sessionCommand.exec(["uwsm", "stop"]);
        else
            sessionCommand.exec(["systemctl", root.sessionAction]);
    }

    function refreshBrightness() {
        root.statusController.refreshBrightness();
        root.statusController.refreshExternalBrightness();
    }

    function setBrightness(value) {
        root.statusController.setBrightness(value);
    }

    function openBrightnessPage() {
        root.page = "brightness";
        root.statusController.externalBrightnessError = "";
        root.refreshBrightness();
    }

    function closeBrightnessPage() {
        root.page = "main";
    }

    function openStoragePage() {
        root.page = "storage";
        root.storageController.error = "";
        root.storageController.message = "";
        root.storageController.refresh();
    }

    function closeStoragePage() {
        root.cancelStorageUnlock(false);
        root.page = "main";
    }

    function beginStorageUnlock(volume) {
        root.storageController.error = "";
        root.storageController.message = "";
        root.storagePasswordVolume = volume;
        storagePasswordInput.text = "";
        Qt.callLater(function() { storagePasswordInput.focusInput(); });
    }

    function cancelStorageUnlock(showMessage) {
        storagePasswordInput.text = "";
        root.storagePasswordVolume = null;
        if (showMessage) {
            root.storageController.error = "";
            root.storageController.message = "Unlock cancelled.";
        }
    }

    function submitStorageUnlock() {
        if (root.storagePasswordVolume === null
                || root.storageController.busyDevice.length > 0)
            return;
        if (storagePasswordInput.text.length === 0) {
            root.storageController.error = "Enter the drive passphrase.";
            storagePasswordInput.focusInput();
            return;
        }
        const passphrase = storagePasswordInput.text;
        storagePasswordInput.text = "";
        root.storageController.unlock(root.storagePasswordVolume, passphrase);
    }

    function reconcileStorageUnlockPrompt() {
        if (root.storagePasswordVolume === null)
            return;
        const device = String(root.storagePasswordVolume.device || "");
        for (let index = 0; index < root.storageController.volumes.length; ++index) {
            if (String(root.storageController.volumes[index].device || "") === device) {
                root.storagePasswordVolume = root.storageController.volumes[index];
                if (root.storagePasswordVolume.unlocked)
                    root.cancelStorageUnlock(false);
                return;
            }
        }
        root.cancelStorageUnlock(false);
        root.storageController.error = "The encrypted drive was disconnected.";
    }

    function openThemePage() {
        root.page = "theme";
        root.themeController.refresh();
    }

    function closeThemePage() {
        root.page = "main";
    }

    function openWindowRulesPage() {
        root.page = "windows";
        root.windowRulesController.refresh();
    }

    function closeWindowRulesPage() {
        root.page = "main";
    }

    anchor.item: anchorItem
    anchor.edges: Edges.Bottom | Edges.Right
    anchor.gravity: Edges.Bottom | Edges.Left
    anchor.margins.top: Theme.spaceXl + 6
    implicitWidth: 306
    implicitHeight: page === "wifi" ? (passwordNetwork !== null ? 500 : 420)
        : page === "enterprise" ? 560
        : page === "bluetooth" ? 420
        : page === "brightness" ? Math.min(540,
            245 + root.externalBrightnessMonitors.length * 80)
        : page === "storage" ? (storagePasswordVolume !== null ? 540 : 460)
        : page === "theme" ? 448
        : page === "windows" ? 500 : 394
    color: "transparent"
    grabFocus: true

    Shortcut { sequence: "Escape"; onActivated: root.visible = false }

    Connections {
        target: root.storageController
        function onVolumesChanged() { root.reconcileStorageUnlockPrompt(); }
        function onUnlockSucceeded(device) {
            if (root.storagePasswordVolume !== null
                    && String(root.storagePasswordVolume.device || "") === device)
                root.cancelStorageUnlock(false);
        }
        function onUnlockFailed(device) {
            if (root.storagePasswordVolume !== null
                    && String(root.storagePasswordVolume.device || "") === device
                    && root.page === "storage")
                Qt.callLater(function() { storagePasswordInput.focusInput(); });
        }
    }

    onVisibleChanged: {
        if (visible) {
            refreshBrightness();
            root.storageController.refresh();
        } else if (page !== "main") {
            if (page === "wifi")
                closeWifiPage();
            else if (page === "enterprise") {
                enterpriseWifiPage.cancel();
                root.enterpriseNetwork = null;
                if (root.wifiDevice !== null)
                    root.wifiDevice.scannerEnabled = false;
                root.page = "main";
            }
            else if (page === "bluetooth")
                closeBluetoothPage();
            else if (page === "brightness")
                closeBrightnessPage();
            else if (page === "storage")
                closeStoragePage();
            else if (page === "theme")
                closeThemePage();
            else if (page === "windows")
                closeWindowRulesPage();
            else
                closeSessionPage();
        }
    }

    Process {
        id: sessionCommand
        onExited: function(exitCode) {
            if (exitCode !== 0)
                root.sessionError = "The session action failed (exit " + exitCode + ").";
            else if (root.sessionAction === "suspend")
                root.closeSessionPage();
        }
    }

    Process {
        id: bluetoothPairProcess
        stdinEnabled: true
        stdout: StdioCollector {
            id: bluetoothPairStdout
            waitForEnd: false
            onDataChanged: root.parseBluetoothPairOutput(text)
        }
        stderr: StdioCollector {
            id: bluetoothPairStderr
            waitForEnd: false
            onDataChanged: root.parseBluetoothPairOutput(
                bluetoothPairStdout.text + "\n" + text)
        }
        onExited: function(exitCode) {
            bluetoothPairTimeoutTimer.stop();
            root.bluetoothPairRemaining = 0;
            const output = bluetoothPairStdout.text + "\n" + bluetoothPairStderr.text;
            const cleanOutput = root.cleanBluetoothOutput(output);
            const explicitFailure = /not available|Failed to pair|Authentication(?:Canceled|Rejected|Failed|Timeout)/i.test(cleanOutput);
            const reportedSuccess = !explicitFailure && (root.pendingBluetoothDevice !== null
                && root.pendingBluetoothDevice.paired
                || /Pairing successful|Paired:\s*yes/i.test(cleanOutput));
            root.bluetoothPromptType = "";
            root.bluetoothPromptValue = "";
            bluetoothPinInput.text = "";
            if (!root.bluetoothPairDismissed && reportedSuccess) {
                root.bluetoothPairStateChecks = 8;
                root.bluetoothMessage = "Pairing command completed. Verifying BlueZ state…";
                bluetoothPairStateVerifyTimer.start();
            } else if (!root.bluetoothPairDismissed) {
                root.bluetoothError = root.friendlyBluetoothPairError(output);
                root.pendingBluetoothDevice = null;
                root.pendingBluetoothAction = "";
                root.pendingBluetoothAddress = "";
                root.pendingBluetoothName = "";
            }
            root.bluetoothPairName = "";
        }
    }

    Connections {
        target: root.bluetoothAdapter
        function onEnabledChanged() {
            if (root.bluetoothAdapter !== null && !root.bluetoothAdapter.enabled
                    && root.pendingBluetoothAction.length > 0)
                root.cancelVanishedBluetoothOperation(
                    "Bluetooth turned off before the operation completed. Turn it on and retry.");
            else if (root.bluetoothAdapter !== null && root.bluetoothAdapter.enabled
                    && root.page === "bluetooth") {
                root.bluetoothAdapter.pairable = true;
                root.bluetoothAdapter.discovering = true;
            }
        }
    }

    Timer {
        id: forgetConfirmationTimer
        interval: 4000
        onTriggered: root.pendingForgetUuid = ""
    }

    Timer {
        id: bluetoothForgetConfirmationTimer
        interval: 4000
        onTriggered: root.pendingBluetoothForgetAddress = ""
    }

    Timer {
        id: bluetoothOperationTimer
        interval: 20000
        onTriggered: {
            const action = root.pendingBluetoothAction;
            const device = root.pendingBluetoothDevice;
            root.pendingBluetoothDevice = null;
            root.pendingBluetoothAction = "";
            const name = root.pendingBluetoothName.length > 0
                ? root.pendingBluetoothName : device !== null && device.name.length > 0
                    ? device.name : "the device";
            root.pendingBluetoothAddress = "";
            root.pendingBluetoothName = "";
            root.bluetoothConnectionWasObserved = false;
            if (action === "connect" || action === "pair-connect")
                root.bluetoothError = "Could not connect to “" + name + "”. Make sure it is awake, nearby, and not connected elsewhere.";
            else if (action === "disconnect")
                root.bluetoothError = "“" + name + "” did not acknowledge the disconnect request.";
            else if (action === "forget")
                root.bluetoothError = "BlueZ could not remove “" + name + "”. Try turning Bluetooth off and on, then retry.";
            else
                root.bluetoothError = "The Bluetooth operation timed out. Put the device in pairing mode and try again.";
        }
    }

    Timer {
        id: bluetoothConnectionVerifyTimer
        interval: 2500
        onTriggered: root.finishBluetoothConnectionVerification()
    }

    Timer {
        id: bluetoothPairStateVerifyTimer
        interval: 250
        repeat: true
        onTriggered: root.verifyBluetoothPairState()
    }

    Timer {
        id: bluetoothPairTimeoutTimer
        interval: 1000
        repeat: true
        onTriggered: {
            root.bluetoothPairRemaining = Math.max(0, root.bluetoothPairRemaining - 1);
            if (root.bluetoothPairRemaining > 0)
                return;
            bluetoothPairTimeoutTimer.stop();
            if (bluetoothPairProcess.running) {
                root.bluetoothPairDismissed = true;
                bluetoothPairProcess.signal(2);
            }
            root.pendingBluetoothDevice = null;
            root.pendingBluetoothAction = "";
            root.pendingBluetoothAddress = "";
            root.pendingBluetoothName = "";
            root.bluetoothPairStateChecks = 0;
            root.bluetoothPromptType = "";
            root.bluetoothPromptValue = "";
            root.bluetoothMessage = "";
            root.bluetoothError = "Pairing timed out. Put the device back in pairing mode and try again.";
        }
    }

    PopoverSurface {
        shown: root.visible
        anchors.fill: parent
        Column {
            id: mainPage
            anchors.fill: parent
            anchors.margins: Theme.spaceLg
            spacing: Theme.spaceMd
            visible: root.page === "main"

            Item {
                width: parent.width
                height: 30

                Text {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Quick settings"
                    color: Theme.text
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize(16)
                    font.weight: Theme.strongWeight
                }

                Rectangle {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    width: 30
                    height: 30
                    radius: Theme.styledRadius(10, Theme.radiusSmall)
                    color: settingsHover.hovered ? Theme.surfaceHover : "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: "⚙"
                        color: settingsHover.hovered ? Theme.text : Theme.textMuted
                        font.family: Theme.fontFamily
                        font.weight: Theme.bodyWeight
                        font.pixelSize: Theme.fontSize(15)
                    }

                    HoverHandler { id: settingsHover }
                    TapHandler { onTapped: root.settingsRequested() }
                }
            }

            Grid {
                columns: 2
                columnSpacing: Theme.spaceSm
                rowSpacing: Theme.spaceSm

                QuickSettingTile {
                    symbol: "Wi"
                    title: "Wi-Fi"
                    highlightColor: Theme.blue
                    detail: root.wifiDetail()
                    active: root.wifiAvailable && Networking.wifiEnabled
                    available: root.wifiAvailable
                    showDetails: Networking.wifiEnabled
                    onToggled: Networking.wifiEnabled = !Networking.wifiEnabled
                    onDetailsRequested: root.openWifiPage()
                }

                QuickSettingTile {
                    symbol: "Bt"
                    title: "Bluetooth"
                    highlightColor: Theme.purple
                    detail: root.bluetoothDetail()
                    active: root.bluetoothAvailable && root.bluetoothAdapter.enabled
                    available: root.bluetoothAvailable
                    showDetails: root.bluetoothAvailable && root.bluetoothAdapter.enabled
                    onToggled: root.bluetoothAdapter.enabled = !root.bluetoothAdapter.enabled
                    onDetailsRequested: root.openBluetoothPage()
                }

                QuickSettingTile {
                    symbol: "F"
                    title: "Focus"
                    highlightColor: Theme.sage
                    detail: root.modeController.pendingMode.length > 0
                        ? "Changing…"
                        : root.modeController.mode === "focus" ? "Quiet and calm" : "Off"
                    active: root.modeController.mode === "focus"
                    available: root.modeController.loaded
                        && root.modeController.pendingMode.length === 0
                    onToggled: root.modeController.toggleFocus()
                }

                QuickSettingTile {
                    symbol: "G"
                    title: "Gaming"
                    highlightColor: Theme.warning
                    detail: root.modeController.pendingMode.length > 0
                        ? "Changing…"
                        : root.modeController.mode === "game" ? "Performance" : "Off"
                    active: root.modeController.mode === "game"
                    available: root.modeController.loaded
                        && root.modeController.pendingMode.length === 0
                    onToggled: root.modeController.toggleGame()
                }

                QuickSettingTile {
                    symbol: "Th"
                    title: "Theme"
                    highlightColor: Theme.cyan
                    detail: root.themeController.busy ? "Changing…" : root.themeController.activeName
                    active: root.themeController.mode === "automatic"
                    available: root.themeController.loaded && !root.themeController.busy
                    showDetails: true
                    onToggled: root.openThemePage()
                    onDetailsRequested: root.openThemePage()
                }

                QuickSettingTile {
                    symbol: "↥"
                    title: "Storage"
                    highlightColor: Theme.sage
                    detail: !root.storageController.available && !root.storageController.mtpAvailable
                        ? "Unavailable"
                        : root.storageController.count === 0 ? "No devices"
                        : root.storageController.count === 1 ? "1 device"
                        : root.storageController.count + " devices"
                    active: root.storageController.count > 0
                    available: root.storageController.available || root.storageController.mtpAvailable
                    showDetails: true
                    onToggled: root.openStoragePage()
                    onDetailsRequested: root.openStoragePage()
                }

            }

            Row {
                width: parent.width
                spacing: Theme.spaceMd

                Text {
                    width: 18
                    height: 24
                    verticalAlignment: Text.AlignVCenter
                    text: "☼"
                    color: Theme.accent
                    font.pixelSize: Theme.fontSize(15)
                }

                Slider {
                    id: brightnessSlider
                    width: parent.width - 56
                    height: 24
                    from: 0.01
                    to: 1
                    value: root.brightness
                    enabled: root.brightnessAvailable
                    opacity: enabled ? 1 : 0.5
                    onMoved: root.setBrightness(value)

                    background: Rectangle {
                        x: brightnessSlider.leftPadding
                        y: brightnessSlider.topPadding + brightnessSlider.availableHeight / 2 - height / 2
                        width: brightnessSlider.availableWidth
                        height: 5
                        radius: 3
                        color: Theme.surfaceHover

                        Rectangle {
                            width: brightnessSlider.visualPosition * parent.width
                            height: parent.height
                            radius: parent.radius
                            color: Theme.accent
                        }
                    }

                    handle: Rectangle {
                        x: brightnessSlider.leftPadding + brightnessSlider.visualPosition * (brightnessSlider.availableWidth - width)
                        y: brightnessSlider.topPadding + brightnessSlider.availableHeight / 2 - height / 2
                        width: 14
                        height: 14
                        radius: 7
                        color: Theme.text
                        border.width: 3
                        border.color: Theme.accent
                    }
                }

                Text {
                    width: 14
                    height: 24
                    verticalAlignment: Text.AlignVCenter
                    horizontalAlignment: Text.AlignHCenter
                    text: "›"
                    color: brightnessDetailsHover.hovered ? Theme.text : Theme.textMuted
                    font.family: Theme.monoFamily
                    font.weight: Theme.bodyWeight
                    font.pixelSize: Theme.fontSize(15)
                    HoverHandler { id: brightnessDetailsHover }
                    TapHandler { onTapped: root.openBrightnessPage() }
                }
            }

            Rectangle {
                width: parent.width
                height: 1
                color: Theme.border
            }

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: Theme.spaceSm

                Repeater {
                    model: [
                        { "label": "lock", "available": true },
                        { "label": "logout", "available": true },
                        { "label": "power", "available": true }
                    ]

                    Rectangle {
                        id: actionButton
                        required property var modelData
                        width: 78
                        height: 30
                        radius: Theme.styledRadius(11, Theme.radiusSmall)
                        color: actionHover.hovered && modelData.available ? Theme.surfaceHover : "transparent"
                        opacity: modelData.available ? 1 : 0.45

                        Text {
                            anchors.centerIn: parent
                            text: actionButton.modelData.label
                            color: actionButton.modelData.label === "power" ? Theme.danger : Theme.textMuted
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize(11)
                            font.weight: Theme.mediumWeight
                        }

                        HoverHandler { id: actionHover }
                        TapHandler {
                            enabled: actionButton.modelData.available
                            onTapped: {
                                if (actionButton.modelData.label === "lock") {
                                    root.visible = false;
                                    Quickshell.execDetached(["hyprlock"]);
                                } else if (actionButton.modelData.label === "logout") {
                                    root.openSessionPage("logout");
                                } else {
                                    root.openSessionPage("");
                                }
                            }
                        }
                    }
                }
            }
        }

        Column {
            id: brightnessPage
            anchors.fill: parent
            anchors.margins: Theme.spaceLg
            spacing: Theme.spaceSm
            visible: root.page === "brightness"

            Item {
                width: parent.width
                height: 34

                Rectangle {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    width: 30
                    height: 30
                    radius: Theme.styledRadius(10, Theme.radiusSmall)
                    color: brightnessBackHover.hovered ? Theme.surfaceHover : "transparent"
                    Text { anchors.centerIn: parent; text: "‹"; color: Theme.textMuted; font.family: Theme.fontFamily; font.weight: Theme.bodyWeight; font.pixelSize: Theme.fontSize(20) }
                    HoverHandler { id: brightnessBackHover }
                    TapHandler { onTapped: root.closeBrightnessPage() }
                }

                Column {
                    anchors.left: parent.left
                    anchors.leftMargin: 42
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 1
                    Text { text: "Brightness"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSize(15); font.weight: Theme.strongWeight }
                    Text { text: "Internal and DDC/CI displays"; color: Theme.textMuted; font.family: Theme.fontFamily; font.weight: Theme.bodyWeight; font.pixelSize: Theme.fontSize(9) }
                }

                Rectangle {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    width: 30
                    height: 30
                    radius: Theme.styledRadius(10, Theme.radiusSmall)
                    color: brightnessRefreshHover.hovered ? Theme.surfaceHover : "transparent"
                    Text { anchors.centerIn: parent; text: "↻"; color: Theme.textMuted; font.family: Theme.monoFamily; font.weight: Theme.bodyWeight; font.pixelSize: Theme.fontSize(13) }
                    HoverHandler { id: brightnessRefreshHover }
                    TapHandler { onTapped: root.refreshBrightness() }
                }
            }

            Flickable {
                id: brightnessFlickable
                width: parent.width
                height: parent.height - 34 - Theme.spaceSm
                contentWidth: width
                contentHeight: brightnessContent.height
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded; width: 5 }

                Column {
                    id: brightnessContent
                    width: parent.width
                    spacing: Theme.spaceSm

                    Text { text: "Built-in display"; color: Theme.textMuted; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSize(9); font.weight: Theme.strongWeight }

                    Rectangle {
                        width: parent.width
                        height: 62
                        radius: Theme.styledRadius(12, Theme.radiusMedium)
                        color: Theme.surface
                        border.width: 1
                        border.color: Theme.border

                        Text {
                            anchors.left: parent.left
                            anchors.leftMargin: Theme.spaceMd
                            anchors.top: parent.top
                            anchors.topMargin: 8
                            text: root.brightnessAvailable ? "Laptop panel" : "No internal backlight"
                            color: Theme.text
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize(10)
                            font.weight: Theme.strongWeight
                        }
                        Text {
                            anchors.right: parent.right
                            anchors.rightMargin: Theme.spaceMd
                            anchors.top: parent.top
                            anchors.topMargin: 8
                            text: root.brightnessAvailable ? Math.round(root.brightness * 100) + "%" : "unavailable"
                            color: Theme.textMuted
                            font.family: Theme.monoFamily
                            font.weight: Theme.bodyWeight
                            font.pixelSize: Theme.fontSize(8)
                        }
                        Slider {
                            id: brightnessDetailSlider
                            anchors.left: parent.left
                            anchors.leftMargin: Theme.spaceMd
                            anchors.right: parent.right
                            anchors.rightMargin: Theme.spaceMd
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: 6
                            height: 27
                            from: 0.01
                            to: 1
                            value: root.brightness
                            enabled: root.brightnessAvailable
                            opacity: enabled ? 1 : 0.5
                            onMoved: root.setBrightness(value)
                            background: Rectangle {
                                x: brightnessDetailSlider.leftPadding
                                y: brightnessDetailSlider.topPadding + brightnessDetailSlider.availableHeight / 2 - height / 2
                                width: brightnessDetailSlider.availableWidth
                                height: 5
                                radius: 3
                                color: Theme.surfaceHover
                                Rectangle { width: brightnessDetailSlider.visualPosition * parent.width; height: parent.height; radius: parent.radius; color: Theme.accent }
                            }
                            handle: Rectangle {
                                x: brightnessDetailSlider.leftPadding + brightnessDetailSlider.visualPosition * (brightnessDetailSlider.availableWidth - width)
                                y: brightnessDetailSlider.topPadding + brightnessDetailSlider.availableHeight / 2 - height / 2
                                width: 13; height: 13; radius: 7; color: Theme.text; border.width: 3; border.color: Theme.accent
                            }
                        }
                    }

                    Text { text: "External displays"; color: Theme.textMuted; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSize(9); font.weight: Theme.strongWeight; topPadding: 3 }

                    Repeater {
                        model: root.externalBrightnessMonitors
                        ExternalBrightnessRow {
                            required property var modelData
                            width: brightnessContent.width
                            monitor: modelData
                            busy: root.statusController.externalBrightnessBusyBus === String(modelData.bus || "")
                            onSetRequested: function(bus, fingerprint, value) {
                                root.statusController.setExternalBrightness(bus, fingerprint, value);
                            }
                        }
                    }

                    Text {
                        width: parent.width
                        visible: root.externalBrightnessMonitors.length === 0
                        text: !root.externalBrightnessToolAvailable
                            ? "Install ddcutil to discover DDC/CI-capable monitors."
                            : "No DDC/CI-capable external monitor was detected. Some displays require DDC/CI to be enabled in their on-screen menu."
                        wrapMode: Text.Wrap
                        color: Theme.textMuted
                        font.family: Theme.fontFamily
                        font.weight: Theme.bodyWeight
                        font.pixelSize: Theme.fontSize(9)
                    }

                    FeedbackText {
                        width: parent.width
                        text: root.externalBrightnessToolAvailable
                            ? root.statusController.externalBrightnessError : ""
                        tone: "error"
                    }

                    Text {
                        width: parent.width
                        visible: root.statusController.externalBrightnessMessage.length > 0
                        text: root.statusController.externalBrightnessMessage
                        wrapMode: Text.Wrap
                        color: Theme.sage
                        font.family: Theme.fontFamily
                        font.weight: Theme.bodyWeight
                        font.pixelSize: Theme.fontSize(9)
                    }
                }

                WheelHandler {
                    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                    onWheel: function(event) {
                        const delta = event.pixelDelta.y !== 0 ? event.pixelDelta.y : event.angleDelta.y / 2;
                        const maximumY = Math.max(0, brightnessFlickable.contentHeight - brightnessFlickable.height);
                        brightnessFlickable.contentY = Math.max(0, Math.min(brightnessFlickable.contentY - delta, maximumY));
                        event.accepted = true;
                    }
                }
            }
        }

        Column {
            id: storagePage
            anchors.fill: parent
            anchors.margins: Theme.spaceLg
            spacing: Theme.spaceSm
            visible: root.page === "storage"

            Item {
                width: parent.width
                height: 34

                Rectangle {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    width: 30
                    height: 30
                    radius: Theme.styledRadius(10, Theme.radiusSmall)
                    color: storageBackHover.hovered ? Theme.surfaceHover : "transparent"
                    Text { anchors.centerIn: parent; text: "‹"; color: Theme.textMuted; font.family: Theme.fontFamily; font.weight: Theme.bodyWeight; font.pixelSize: Theme.fontSize(20) }
                    HoverHandler { id: storageBackHover }
                    TapHandler { onTapped: root.closeStoragePage() }
                }

                Column {
                    anchors.left: parent.left
                    anchors.leftMargin: 42
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 1
                    Text { text: "Storage and phones"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSize(15); font.weight: Theme.strongWeight }
                    Text { text: "USB drives, SD cards, and MTP devices"; color: Theme.textMuted; font.family: Theme.fontFamily; font.weight: Theme.bodyWeight; font.pixelSize: Theme.fontSize(9) }
                }

                Rectangle {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    width: 30
                    height: 30
                    radius: Theme.styledRadius(10, Theme.radiusSmall)
                    color: storageRefreshHover.hovered ? Theme.surfaceHover : "transparent"
                    Text { anchors.centerIn: parent; text: "↻"; color: Theme.textMuted; font.family: Theme.monoFamily; font.weight: Theme.bodyWeight; font.pixelSize: Theme.fontSize(13) }
                    HoverHandler { id: storageRefreshHover }
                    TapHandler { onTapped: root.storageController.refresh() }
                }
            }

            SettingsToggle {
                width: parent.width
                title: "Mount automatically"
                description: "Make newly attached media ready to use immediately."
                checked: root.storageController.automount
                available: root.storageController.available
                unavailableReason: "UDisks is required to manage removable storage."
                onToggled: function(checked) { root.storageController.setAutomount(checked); }
            }

            FeedbackText {
                width: parent.width
                text: root.storageController.error
                tone: "error"
            }

            FeedbackText {
                width: parent.width
                text: root.storageController.error.length > 0 ? "" : root.storageController.message
                tone: "success"
            }

            Rectangle {
                width: parent.width
                height: root.storagePasswordVolume !== null ? 100 : 0
                visible: root.storagePasswordVolume !== null
                radius: Theme.styledRadius(13, Theme.radiusMedium)
                color: Theme.surface
                border.width: 1
                border.color: Theme.border

                Column {
                    anchors.fill: parent
                    anchors.margins: Theme.spaceSm
                    spacing: Theme.spaceXs

                    FormField {
                        id: storagePasswordInput
                        width: parent.width
                        label: root.storagePasswordVolume !== null
                            ? "PASSPHRASE · " + String(root.storagePasswordVolume.name || "ENCRYPTED DRIVE")
                            : "PASSPHRASE"
                        placeholder: "Drive passphrase"
                        echoMode: TextInput.Password
                        onAccepted: root.submitStorageUnlock()
                    }

                    Row {
                        anchors.right: parent.right
                        spacing: Theme.spaceXs

                        ActionButton {
                            label: "Cancel"
                            implicitWidth: 62
                            implicitHeight: 30
                            available: root.storageController.busyDevice.length === 0
                            unavailableReason: "Wait for the current unlock attempt to finish."
                            onChosen: root.cancelStorageUnlock(true)
                        }

                        ActionButton {
                            label: root.storageController.busyDevice.length > 0
                                ? "Unlocking…" : "Unlock & open"
                            implicitWidth: 104
                            implicitHeight: 30
                            available: root.storageController.busyDevice.length === 0
                                && storagePasswordInput.text.length > 0
                            unavailableReason: storagePasswordInput.text.length === 0
                                ? "Enter the drive passphrase." : "An unlock attempt is already running."
                            onChosen: root.submitStorageUnlock()
                        }
                    }
                }
            }

            Flickable {
                width: parent.width
                height: parent.height - 34 - 50 - Theme.spaceSm * 2
                    - (root.storageController.error.length > 0 || root.storageController.message.length > 0 ? 28 : 0)
                    - (root.storagePasswordVolume !== null ? 100 + Theme.spaceSm : 0)
                contentWidth: width
                contentHeight: storageList.height
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded; width: 5 }

                Column {
                    id: storageList
                    width: parent.width
                    spacing: Theme.spaceSm

                    FeedbackText {
                        width: storageList.width
                        visible: !root.storageController.mtpAvailable
                            || root.storageController.mtpError.length > 0
                        text: !root.storageController.mtpAvailable
                            ? "Phone browsing is unavailable · install gvfs-mtp"
                            : root.storageController.mtpError
                        tone: "warning"
                    }

                    Text {
                        visible: root.storageController.phones.length > 0
                        text: "PHONES"
                        color: Theme.textMuted
                        font.family: Theme.monoFamily
                        font.pixelSize: Theme.fontSize(8)
                        font.weight: Theme.strongWeight
                    }

                    Repeater {
                        model: root.storageController.phones
                        PhoneDeviceRow {
                            required property var modelData
                            width: storageList.width
                            phone: modelData
                            busy: root.storageController.phoneBusyId === String(modelData.id || "")
                            onOpenRequested: root.storageController.openPhone(modelData)
                        }
                    }

                    Text {
                        visible: root.storageController.volumes.length > 0
                            && root.storageController.phones.length > 0
                        text: "DRIVES"
                        color: Theme.textMuted
                        font.family: Theme.monoFamily
                        font.pixelSize: Theme.fontSize(8)
                        font.weight: Theme.strongWeight
                    }

                    Repeater {
                        model: root.storageController.volumes
                        StorageDeviceRow {
                            required property var modelData
                            width: storageList.width
                            volume: modelData
                            busy: root.storageController.busyDevice === String(modelData.device || "")
                            onOpenRequested: root.storageController.open(modelData)
                            onUnlockRequested: root.beginStorageUnlock(modelData)
                            onEjectRequested: root.storageController.eject(modelData)
                        }
                    }

                    EmptyState {
                        width: storageList.width
                        height: 150
                        visible: root.storageController.count === 0
                        text: !root.storageController.available && !root.storageController.mtpAvailable
                            ? "Device support is unavailable. Install UDisks and gvfs-mtp, then refresh."
                            : root.storageController.mtpAvailable
                                ? "Unlock a phone and choose File transfer, or attach a USB drive or SD card."
                                : "Attach a USB drive or SD card and it will appear here."
                    }
                }
            }
        }

        Column {
            id: windowsPage
            anchors.fill: parent
            anchors.margins: Theme.spaceLg
            spacing: Theme.spaceSm
            visible: root.page === "windows"

            Item {
                width: parent.width
                height: 34

                Rectangle {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    width: 30
                    height: 30
                    radius: Theme.styledRadius(10, Theme.radiusSmall)
                    color: windowsBackHover.hovered ? Theme.surfaceHover : "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: "‹"
                        color: Theme.textMuted
                        font.family: Theme.fontFamily
                        font.weight: Theme.bodyWeight
                        font.pixelSize: Theme.fontSize(20)
                    }

                    HoverHandler { id: windowsBackHover }
                    TapHandler { onTapped: root.closeWindowRulesPage() }
                }

                Column {
                    anchors.left: parent.left
                    anchors.leftMargin: 42
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 1

                    Text {
                        text: "Window placement"
                        color: Theme.text
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize(15)
                        font.weight: Theme.strongWeight
                    }

                    Text {
                        text: "Choose where an app opens"
                        color: Theme.textMuted
                        font.family: Theme.fontFamily
                        font.weight: Theme.bodyWeight
                        font.pixelSize: Theme.fontSize(9)
                    }
                }
            }

            Rectangle {
                width: parent.width
                height: 54
                radius: Theme.radiusMedium
                color: Theme.surface
                border.width: 1
                border.color: Theme.border

                Column {
                    anchors.fill: parent
                    anchors.margins: Theme.spaceMd
                    spacing: 3

                    Text {
                        width: parent.width
                        text: root.windowRulesController.activeWindow.title || "No active application"
                        color: Theme.text
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize(11)
                        font.weight: Theme.strongWeight
                        elide: Text.ElideRight
                    }

                    Text {
                        width: parent.width
                        text: root.windowRulesController.activeWindow.class || "Focus an app, then reopen this page"
                        color: Theme.textMuted
                        font.family: Theme.fontFamily
                        font.weight: Theme.bodyWeight
                        font.pixelSize: Theme.fontSize(9)
                        elide: Text.ElideRight
                    }
                }
            }

            Text {
                text: "Default workspace"
                color: Theme.textMuted
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize(10)
                font.weight: Theme.strongWeight
            }

            Grid {
                width: parent.width
                columns: 5
                columnSpacing: Theme.spaceXs
                rowSpacing: Theme.spaceXs

                Repeater {
                    model: 10

                    Rectangle {
                        id: workspaceChoice
                        required property int index
                        width: 46
                        height: 30
                        radius: Theme.styledRadius(10, Theme.radiusSmall)
                        color: workspaceHover.hovered ? Theme.accentSoft : Theme.surface
                        border.width: 1
                        border.color: workspaceHover.hovered ? Theme.accentBorder : Theme.border
                        opacity: root.windowRulesController.busy
                            || !(root.windowRulesController.activeWindow.class || "").length ? 0.5 : 1

                        Text {
                            anchors.centerIn: parent
                            text: workspaceChoice.index + 1
                            color: Theme.text
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize(11)
                            font.weight: Theme.strongWeight
                        }

                        HoverHandler { id: workspaceHover }
                        TapHandler {
                            enabled: !root.windowRulesController.busy
                                && (root.windowRulesController.activeWindow.class || "").length > 0
                            onTapped: root.windowRulesController.assign(workspaceChoice.index + 1)
                        }
                    }
                }
            }

            Row {
                width: parent.width
                spacing: Theme.spaceSm

                Rectangle {
                    width: 127
                    height: 42
                    radius: Theme.radiusMedium
                    color: gameRuleHover.hovered ? Theme.surfaceHover : Theme.surface
                    border.width: 1
                    border.color: Theme.border

                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: Theme.spaceSm
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Game options"
                        color: Theme.text
                        font.family: Theme.fontFamily
                        font.weight: Theme.bodyWeight
                        font.pixelSize: Theme.fontSize(10)
                    }

                    Rectangle {
                        anchors.right: parent.right
                        anchors.rightMargin: Theme.spaceSm
                        anchors.verticalCenter: parent.verticalCenter
                        width: 30
                        height: 18
                        radius: Theme.styledRadius(9, Theme.radiusSmall)
                        color: root.windowRulesController.game ? Theme.warning : Theme.surfaceHover

                        Rectangle {
                            width: 12
                            height: 12
                            radius: 6
                            anchors.verticalCenter: parent.verticalCenter
                            x: root.windowRulesController.game ? parent.width - width - 3 : 3
                            color: root.windowRulesController.game ? Theme.background : Theme.textMuted
                        }
                    }

                    HoverHandler { id: gameRuleHover }
                    TapHandler { onTapped: root.windowRulesController.game = !root.windowRulesController.game }
                }

                Rectangle {
                    width: 127
                    height: 42
                    radius: Theme.radiusMedium
                    color: followRuleHover.hovered ? Theme.surfaceHover : Theme.surface
                    border.width: 1
                    border.color: Theme.border

                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: Theme.spaceSm
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Follow app"
                        color: Theme.text
                        font.family: Theme.fontFamily
                        font.weight: Theme.bodyWeight
                        font.pixelSize: Theme.fontSize(10)
                    }

                    Rectangle {
                        anchors.right: parent.right
                        anchors.rightMargin: Theme.spaceSm
                        anchors.verticalCenter: parent.verticalCenter
                        width: 30
                        height: 18
                        radius: Theme.styledRadius(9, Theme.radiusSmall)
                        color: root.windowRulesController.follow ? Theme.accent : Theme.surfaceHover

                        Rectangle {
                            width: 12
                            height: 12
                            radius: 6
                            anchors.verticalCenter: parent.verticalCenter
                            x: root.windowRulesController.follow ? parent.width - width - 3 : 3
                            color: root.windowRulesController.follow ? Theme.background : Theme.textMuted
                        }
                    }

                    HoverHandler { id: followRuleHover }
                    TapHandler { onTapped: root.windowRulesController.follow = !root.windowRulesController.follow }
                }
            }

            Text {
                text: "Saved applications"
                color: Theme.textMuted
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize(10)
                font.weight: Theme.strongWeight
            }

            ScrollableList {
                width: parent.width
                height: 112
                model: root.windowRulesController.rules

                delegate: Rectangle {
                    id: savedRule
                    required property var modelData
                    width: ListView.view.width
                    height: 34
                    radius: Theme.styledRadius(10, Theme.radiusSmall)
                    color: Theme.surface
                    border.width: 1
                    border.color: Theme.border

                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: Theme.spaceSm
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 64
                        text: savedRule.modelData.name + "  ·  " + savedRule.modelData.workspace
                            + (savedRule.modelData.game ? "  game" : "")
                            + (savedRule.modelData.autoGame ? "  automatic" : "")
                        color: Theme.text
                        font.family: Theme.fontFamily
                        font.weight: Theme.bodyWeight
                        font.pixelSize: Theme.fontSize(10)
                        elide: Text.ElideRight
                    }

                    Text {
                        anchors.right: parent.right
                        anchors.rightMargin: Theme.spaceMd
                        anchors.verticalCenter: parent.verticalCenter
                        text: "remove"
                        color: savedRuleHover.hovered ? Theme.danger : Theme.textMuted
                        font.family: Theme.fontFamily
                        font.weight: Theme.bodyWeight
                        font.pixelSize: Theme.fontSize(9)
                    }

                    HoverHandler { id: savedRuleHover }
                    TapHandler { onTapped: root.windowRulesController.remove(savedRule.modelData.id) }
                }

                EmptyState {
                    anchors.centerIn: parent
                    visible: root.windowRulesController.rules.length === 0
                    text: "No saved app rules yet"
                }
            }

            FeedbackText {
                width: parent.width
                text: root.windowRulesController.error
                tone: "error"
            }
        }

        Column {
            id: themePage
            anchors.fill: parent
            anchors.margins: Theme.spaceLg
            spacing: Theme.spaceSm
            visible: root.page === "theme"

            Item {
                width: parent.width
                height: 34

                Rectangle {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    width: 30
                    height: 30
                    radius: Theme.styledRadius(10, Theme.radiusSmall)
                    color: themeBackHover.hovered ? Theme.surfaceHover : "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: "‹"
                        color: Theme.textMuted
                        font.family: Theme.fontFamily
                        font.weight: Theme.bodyWeight
                        font.pixelSize: Theme.fontSize(20)
                    }

                    HoverHandler { id: themeBackHover }
                    TapHandler { onTapped: root.closeThemePage() }
                }

                Column {
                    anchors.left: parent.left
                    anchors.leftMargin: 42
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 1

                    Text {
                        text: "Color scheme"
                        color: Theme.text
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize(15)
                        font.weight: Theme.strongWeight
                    }

                    Text {
                        text: root.themeController.activeName
                        color: Theme.textMuted
                        font.family: Theme.fontFamily
                        font.weight: Theme.bodyWeight
                        font.pixelSize: Theme.fontSize(9)
                    }
                }
            }

            Flickable {
                id: themeFlickable
                width: parent.width
                height: parent.height - 34 - Theme.spaceSm
                contentWidth: width
                contentHeight: themeOptions.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                flickableDirection: Flickable.VerticalFlick

                ScrollBar.vertical: ScrollBar {
                    policy: ScrollBar.AsNeeded
                    width: 5
                }

                Column {
                    id: themeOptions
                    width: themeFlickable.width - 10
                    spacing: Theme.spaceSm

            Rectangle {
                width: parent.width
                height: 54
                radius: Theme.radiusMedium
                color: Theme.surface
                border.width: 1
                border.color: Theme.border

                Column {
                    anchors.left: parent.left
                    anchors.leftMargin: Theme.spaceMd
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2

                    Text {
                        text: "Follow primary wallpaper"
                        color: Theme.text
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize(12)
                        font.weight: Theme.strongWeight
                    }

                    Text {
                        text: root.themeController.mode === "automatic"
                            ? "Automatic palette enabled" : "Manual theme selection"
                        color: Theme.textMuted
                        font.family: Theme.fontFamily
                        font.weight: Theme.bodyWeight
                        font.pixelSize: Theme.fontSize(9)
                    }
                }

                Rectangle {
                    anchors.right: parent.right
                    anchors.rightMargin: Theme.spaceMd
                    anchors.verticalCenter: parent.verticalCenter
                    width: 44
                    height: 24
                    radius: Theme.styledRadius(12, Theme.radiusMedium)
                    color: root.themeController.mode === "automatic" ? Theme.accent : Theme.surfaceHover
                    border.width: 1
                    border.color: root.themeController.mode === "automatic" ? Theme.accentBorder : Theme.border

                    Rectangle {
                        width: 18
                        height: 18
                        radius: Theme.styledRadius(9, Theme.radiusSmall)
                        anchors.verticalCenter: parent.verticalCenter
                        x: root.themeController.mode === "automatic" ? parent.width - width - 3 : 3
                        color: root.themeController.mode === "automatic" ? Theme.background : Theme.textMuted
                        Behavior on x { NumberAnimation { duration: Theme.animationFast } }
                    }
                }

                HoverHandler { id: automaticHover }
                TapHandler {
                    enabled: !root.themeController.busy
                    onTapped: root.themeController.setAutomatic(root.themeController.mode !== "automatic")
                }
            }

            Row {
                width: parent.width

                Text {
                    id: presetsLabel
                    text: "Presets"
                    color: Theme.textMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize(10)
                    font.weight: Theme.strongWeight
                }

                Item {
                    width: Math.max(0, parent.width - presetsLabel.width
                        - (regenerateButton.visible ? regenerateButton.width : 0))
                    height: 1
                }

                Text {
                    id: regenerateButton
                    visible: root.themeController.mode === "automatic"
                    text: "regenerate"
                    color: regenerateHover.hovered ? Theme.text : Theme.accent
                    font.family: Theme.fontFamily
                    font.weight: Theme.bodyWeight
                    font.pixelSize: Theme.fontSize(10)
                    HoverHandler { id: regenerateHover }
                    TapHandler {
                        enabled: !root.themeController.busy
                        onTapped: root.themeController.regenerate()
                    }
                }
            }

            Column {
                width: parent.width
                spacing: Theme.spaceXs

                Repeater {
                    model: root.themeController.themes

                    ThemeRow {
                        required property var modelData
                        width: parent.width
                        themeData: modelData
                        selected: root.themeController.mode === "manual"
                            && root.themeController.selectedTheme === modelData.id
                        available: !root.themeController.busy
                        onActivated: root.themeController.setTheme(modelData.id)
                    }
                }
            }

            FeedbackText {
                width: parent.width
                text: root.themeController.error
                tone: "error"
            }
                }

                WheelHandler {
                    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                    onWheel: function(event) {
                        const delta = event.pixelDelta.y !== 0
                            ? event.pixelDelta.y : event.angleDelta.y / 2;
                        const maximumY = Math.max(0, themeFlickable.contentHeight
                            - themeFlickable.height);
                        themeFlickable.contentY = Math.max(0,
                            Math.min(themeFlickable.contentY - delta, maximumY));
                        event.accepted = true;
                    }
                }
            }
        }

        Column {
            id: wifiPage
            anchors.fill: parent
            anchors.margins: Theme.spaceLg
            spacing: Theme.spaceSm
            visible: root.page === "wifi"

            Item {
                width: parent.width
                height: 34

                Rectangle {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    width: 30
                    height: 30
                    radius: Theme.styledRadius(10, Theme.radiusSmall)
                    color: backHover.hovered ? Theme.surfaceHover : "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: "‹"
                        color: Theme.textMuted
                        font.family: Theme.fontFamily
                        font.weight: Theme.bodyWeight
                        font.pixelSize: Theme.fontSize(20)
                    }

                    HoverHandler { id: backHover }
                    TapHandler { onTapped: root.closeWifiPage() }
                }

                Column {
                    anchors.left: parent.left
                    anchors.leftMargin: 42
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 1

                    Text {
                        text: "Wi-Fi"
                        color: Theme.text
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize(15)
                        font.weight: Theme.strongWeight
                    }

                    Text {
                        text: !Networking.wifiHardwareEnabled ? "Wi-Fi is hardware-blocked"
                            : !Networking.wifiEnabled ? "Wireless networking is off"
                            : root.wifiDevice !== null && root.wifiDevice.scannerEnabled
                                ? "Scanning nearby networks" : "Nearby networks"
                        color: Theme.textMuted
                        font.family: Theme.fontFamily
                        font.weight: Theme.bodyWeight
                        font.pixelSize: Theme.fontSize(9)
                    }
                }

                Rectangle {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    width: !Networking.wifiHardwareEnabled ? 58 : 42
                    height: 24
                    radius: Theme.styledRadius(12, Theme.radiusMedium)
                    color: Theme.accentSoft
                    border.width: 1
                    border.color: Theme.accentBorder

                    Text {
                        anchors.centerIn: parent
                        text: !Networking.wifiHardwareEnabled ? "blocked"
                            : Networking.wifiEnabled ? "on" : "off"
                        color: Theme.accent
                        font.family: Theme.monoFamily
                        font.weight: Theme.bodyWeight
                        font.pixelSize: Theme.fontSize(9)
                    }
                }
            }

            Flickable {
                id: wifiNetworkFlickable
                width: parent.width
                height: parent.height - 34 - Theme.spaceSm
                    - (root.passwordNetwork !== null ? 70 + Theme.spaceSm : 0)
                    - (root.wifiNotice.length > 0 ? wifiNoticeText.height + Theme.spaceSm : 0)
                contentWidth: width
                contentHeight: wifiNetworkList.height
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                flickableDirection: Flickable.VerticalFlick

                ScrollBar.vertical: ScrollBar {
                    policy: ScrollBar.AsNeeded
                    width: 5
                }

                Column {
                    id: wifiNetworkList
                    width: parent.width
                    spacing: Theme.spaceXs

                    Rectangle {
                        width: parent.width
                        height: 38
                        visible: root.wifiController.available
                        radius: Theme.styledRadius(12, Theme.radiusMedium)
                        color: savedNetworksHover.hovered ? Theme.surfaceHover : "transparent"

                        Text {
                            anchors.left: parent.left
                            anchors.leftMargin: Theme.spaceMd
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Saved networks · " + root.wifiController.savedNetworks.length
                            color: Theme.text
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize(10)
                            font.weight: Theme.strongWeight
                        }

                        Text {
                            anchors.right: parent.right
                            anchors.rightMargin: Theme.spaceMd
                            anchors.verticalCenter: parent.verticalCenter
                            text: root.savedNetworksExpanded ? "⌃" : "⌄"
                            color: Theme.textMuted
                            font.family: Theme.monoFamily
                            font.weight: Theme.bodyWeight
                            font.pixelSize: Theme.fontSize(10)
                        }

                        HoverHandler { id: savedNetworksHover }
                        TapHandler {
                            onTapped: {
                                root.savedNetworksExpanded = !root.savedNetworksExpanded;
                                root.pendingForgetUuid = "";
                            }
                        }
                    }

                    Column {
                        width: parent.width
                        visible: root.savedNetworksExpanded
                        spacing: Theme.spaceXs

                        Repeater {
                            model: root.wifiController.savedNetworks

                            SavedWifiRow {
                                required property var modelData
                                width: wifiNetworkList.width
                                profile: modelData
                                confirming: root.pendingForgetUuid === String(modelData.uuid || "")
                                busy: root.wifiController.busyUuid === String(modelData.uuid || "")
                                onForgetRequested: root.requestForget(modelData)
                            }
                        }

                        Text {
                            width: parent.width
                            visible: root.wifiController.savedNetworks.length === 0
                            horizontalAlignment: Text.AlignHCenter
                            text: "No saved Wi-Fi networks"
                            color: Theme.textMuted
                            font.family: Theme.fontFamily
                            font.weight: Theme.bodyWeight
                            font.pixelSize: Theme.fontSize(10)
                            topPadding: Theme.spaceSm
                            bottomPadding: Theme.spaceSm
                        }
                    }

                    Repeater {
                        model: root.wifiNetworks

                        WifiNetworkRow {
                            required property var modelData
                            network: modelData
                            onActivated: root.activateNetwork(modelData)
                            onConnectionFailed: function(network, reason) {
                                root.wifiError = root.friendlyWifiFailure(network, reason);
                            }
                            onSavedStateChanged: root.wifiController.refresh()
                        }
                    }

                    Text {
                        width: parent.width
                        visible: root.wifiNetworks.length === 0
                        horizontalAlignment: Text.AlignHCenter
                        text: root.wifiDevice === null ? "No Wi-Fi adapter found"
                            : !Networking.wifiHardwareEnabled ? "The Wi-Fi radio is hardware-blocked"
                            : !Networking.wifiEnabled ? "Turn on Wi-Fi to scan for networks"
                            : root.wifiDevice.scannerEnabled ? "Scanning…" : "No networks found"
                        color: Theme.textMuted
                        font.family: Theme.fontFamily
                        font.weight: Theme.bodyWeight
                        font.pixelSize: Theme.fontSize(11)
                        topPadding: Theme.spaceLg
                    }

                }

                WheelHandler {
                    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                    onWheel: function(event) {
                        const delta = event.pixelDelta.y !== 0
                            ? event.pixelDelta.y
                            : event.angleDelta.y / 2;
                        const maximumY = Math.max(0, wifiNetworkFlickable.contentHeight
                            - wifiNetworkFlickable.height);
                        wifiNetworkFlickable.contentY = Math.max(0,
                            Math.min(wifiNetworkFlickable.contentY - delta, maximumY));
                        event.accepted = true;
                    }
                }
            }

            Rectangle {
                width: parent.width
                height: root.passwordNetwork !== null ? 70 : 0
                visible: root.passwordNetwork !== null
                radius: Theme.radiusMedium
                color: Theme.surface
                border.width: 1
                border.color: passwordInput.activeFocus ? Theme.accentBorder : Theme.border

                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: Theme.spaceMd
                    anchors.top: parent.top
                    anchors.topMargin: Theme.spaceSm
                    text: root.passwordNetwork !== null ? "Password for " + root.passwordNetwork.name : ""
                    color: Theme.textMuted
                    font.family: Theme.fontFamily
                    font.weight: Theme.bodyWeight
                    font.pixelSize: Theme.fontSize(10)
                }

                TextInput {
                    id: passwordInput
                    anchors.left: parent.left
                    anchors.leftMargin: Theme.spaceMd
                    anchors.right: connectButton.left
                    anchors.rightMargin: Theme.spaceSm
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: Theme.spaceSm
                    color: Theme.text
                    selectionColor: Theme.accent
                    selectedTextColor: Theme.background
                    echoMode: TextInput.Password
                    passwordCharacter: "•"
                    font.family: Theme.fontFamily
                    font.weight: Theme.bodyWeight
                    font.pixelSize: Theme.fontSize(13)

                    Keys.onPressed: function(event) {
                        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                            root.submitWifiPassword();
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Escape) {
                            root.passwordNetwork = null;
                            text = "";
                            event.accepted = true;
                        }
                    }
                }

                Rectangle {
                    id: connectButton
                    anchors.right: parent.right
                    anchors.rightMargin: Theme.spaceSm
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: Theme.spaceSm
                    width: 62
                    height: 28
                    radius: Theme.styledRadius(10, Theme.radiusSmall)
                    color: root.wifiPasswordValid() ? Theme.accent : Theme.surfaceHover
                    opacity: root.wifiPasswordValid() ? 1 : 0.5

                    Text {
                        anchors.centerIn: parent
                        text: "connect"
                        color: root.wifiPasswordValid() ? Theme.background : Theme.textMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize(9)
                        font.weight: Theme.strongWeight
                    }

                    TapHandler {
                        enabled: root.wifiPasswordValid()
                        onTapped: root.submitWifiPassword()
                    }
                }
            }

            Text {
                id: wifiNoticeText
                width: parent.width
                visible: root.wifiNotice.length > 0
                wrapMode: Text.Wrap
                text: root.wifiNotice
                color: root.wifiFeedback.length > 0 ? Theme.danger : Theme.sage
                font.family: Theme.fontFamily
                font.weight: Theme.bodyWeight
                font.pixelSize: Theme.fontSize(10)
            }
        }

        EnterpriseWifiPage {
            id: enterpriseWifiPage
            anchors.fill: parent
            anchors.margins: Theme.spaceLg
            visible: root.page === "enterprise"
            helperPath: root.wifiController.helperPath
            deviceName: root.wifiController.device
            network: root.enterpriseNetwork
            onBackRequested: root.closeEnterprisePage()
            onConnectionAccepted: function(networkName) {
                root.wifiController.message = "NetworkManager accepted “" + networkName + "”. Connecting…";
                root.enterpriseNetwork = null;
                root.page = "wifi";
                root.wifiController.refresh();
            }
        }

        Column {
            id: bluetoothPage
            anchors.fill: parent
            anchors.margins: Theme.spaceLg
            spacing: Theme.spaceSm
            visible: root.page === "bluetooth"

            Item {
                width: parent.width
                height: 34

                Rectangle {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    width: 30
                    height: 30
                    radius: Theme.styledRadius(10, Theme.radiusSmall)
                    color: bluetoothBackHover.hovered ? Theme.surfaceHover : "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: "‹"
                        color: Theme.textMuted
                        font.family: Theme.fontFamily
                        font.weight: Theme.bodyWeight
                        font.pixelSize: Theme.fontSize(20)
                    }

                    HoverHandler { id: bluetoothBackHover }
                    TapHandler { onTapped: root.closeBluetoothPage() }
                }

                Column {
                    anchors.left: parent.left
                    anchors.leftMargin: 42
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 1

                    Text {
                        text: "Bluetooth"
                        color: Theme.text
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize(15)
                        font.weight: Theme.strongWeight
                    }

                    Text {
                        text: root.bluetoothAdapter === null ? "No Bluetooth adapter found"
                            : !root.bluetoothAdapter.enabled ? "Bluetooth is off"
                            : root.bluetoothAdapter.discovering ? "Scanning nearby devices"
                            : "Nearby devices"
                        color: Theme.textMuted
                        font.family: Theme.fontFamily
                        font.weight: Theme.bodyWeight
                        font.pixelSize: Theme.fontSize(9)
                    }
                }

                Rectangle {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    width: root.bluetoothAdapter === null ? 70 : 42
                    height: 24
                    radius: Theme.styledRadius(12, Theme.radiusMedium)
                    color: root.bluetoothAdapter !== null && root.bluetoothAdapter.enabled
                        ? Theme.accentSoft : Theme.surface
                    border.width: 1
                    border.color: root.bluetoothAdapter !== null && root.bluetoothAdapter.enabled
                        ? Theme.accentBorder : Theme.border

                    Text {
                        anchors.centerIn: parent
                        text: root.bluetoothAdapter === null ? "unavailable"
                            : root.bluetoothAdapter.enabled ? "on" : "off"
                        color: root.bluetoothAdapter !== null && root.bluetoothAdapter.enabled
                            ? Theme.accent : Theme.textMuted
                        font.family: Theme.monoFamily
                        font.weight: Theme.bodyWeight
                        font.pixelSize: Theme.fontSize(9)
                    }
                }
            }

            Flickable {
                id: bluetoothDeviceFlickable
                width: parent.width
                height: parent.height - 34 - Theme.spaceSm
                contentWidth: width
                contentHeight: bluetoothDeviceList.height
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                flickableDirection: Flickable.VerticalFlick

                ScrollBar.vertical: ScrollBar {
                    policy: ScrollBar.AsNeeded
                    width: 5
                }

                Column {
                    id: bluetoothDeviceList
                    width: parent.width
                    spacing: Theme.spaceXs

                    Rectangle {
                        width: parent.width
                        height: visible ? (root.bluetoothPromptType === "pin"
                            || root.bluetoothPromptType === "passkey" ? 112 : 88) : 0
                        visible: bluetoothPairProcess.running
                        radius: Theme.radiusMedium
                        color: Theme.surface
                        border.width: 1
                        border.color: root.bluetoothPromptType === "confirm"
                            || root.bluetoothPromptType === "authorize"
                            ? Theme.accentBorder : Theme.border

                        Text {
                            anchors.left: parent.left
                            anchors.leftMargin: Theme.spaceMd
                            anchors.top: parent.top
                            anchors.topMargin: Theme.spaceSm
                            text: root.bluetoothPromptType === "confirm" ? "Confirm this passkey"
                                : root.bluetoothPromptType === "authorize" ? "Allow this Bluetooth service?"
                                : root.bluetoothPromptType === "pin" ? "Enter the device PIN"
                                : root.bluetoothPromptType === "passkey" ? "Enter the device passkey"
                                : root.bluetoothPromptType === "display" ? "Type this code on the device"
                                : "Pairing with " + root.bluetoothPairName + "… · "
                                    + root.bluetoothPairRemaining + "s"
                            color: Theme.text
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize(10)
                            font.weight: Theme.strongWeight
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: root.bluetoothPromptValue.length > 0
                            text: root.bluetoothPromptValue
                            color: Theme.accent
                            font.family: Theme.monoFamily
                            font.weight: Theme.bodyWeight
                            font.pixelSize: Theme.fontSize(20)
                            font.letterSpacing: 3
                        }

                        TextInput {
                            id: bluetoothPinInput
                            anchors.left: parent.left
                            anchors.leftMargin: Theme.spaceMd
                            anchors.right: parent.right
                            anchors.rightMargin: Theme.spaceMd
                            anchors.top: parent.top
                            anchors.topMargin: 36
                            height: 28
                            visible: root.bluetoothPromptType === "pin"
                                || root.bluetoothPromptType === "passkey"
                            color: Theme.text
                            selectionColor: Theme.accent
                            selectedTextColor: Theme.background
                            inputMethodHints: root.bluetoothPromptType === "passkey"
                                ? Qt.ImhDigitsOnly : Qt.ImhNone
                            font.family: Theme.monoFamily
                            font.weight: Theme.bodyWeight
                            font.pixelSize: Theme.fontSize(15)
                            maximumLength: root.bluetoothPromptType === "passkey" ? 6 : 16
                            Keys.onPressed: function(event) {
                                if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                                        && root.bluetoothPairInputValid()) {
                                    root.respondBluetoothPairing(text);
                                    event.accepted = true;
                                } else if (event.key === Qt.Key_Escape) {
                                    root.cancelBluetoothPairing();
                                    event.accepted = true;
                                }
                            }
                        }

                        Row {
                            anchors.right: parent.right
                            anchors.rightMargin: Theme.spaceSm
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: Theme.spaceSm
                            spacing: Theme.spaceXs
                            visible: root.bluetoothPromptType === "confirm"
                                || root.bluetoothPromptType === "authorize"
                                || root.bluetoothPromptType === "pin"
                                || root.bluetoothPromptType === "passkey"

                            Rectangle {
                                width: 54; height: 24
                                radius: Theme.styledRadius(9, Theme.radiusSmall)
                                color: cancelPairHover.hovered ? Theme.surfaceHover : "transparent"
                                Text {
                                    anchors.centerIn: parent
                                    text: "cancel"
                                    color: Theme.textMuted
                                    font.family: Theme.fontFamily
                                    font.weight: Theme.bodyWeight
                                    font.pixelSize: Theme.fontSize(9)
                                }
                                HoverHandler { id: cancelPairHover }
                                TapHandler { onTapped: root.cancelBluetoothPairing() }
                            }

                            Rectangle {
                                width: 58; height: 24
                                radius: Theme.styledRadius(9, Theme.radiusSmall)
                                color: Theme.accent
                                opacity: root.bluetoothPromptType === "pin"
                                    || root.bluetoothPromptType === "passkey"
                                    ? (root.bluetoothPairInputValid() ? 1 : 0.45) : 1
                                Text {
                                    anchors.centerIn: parent
                                    text: root.bluetoothPromptType === "confirm"
                                        || root.bluetoothPromptType === "authorize" ? "allow" : "submit"
                                    color: Theme.background
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSize(9)
                                    font.weight: Theme.strongWeight
                                }
                                TapHandler {
                                    enabled: root.bluetoothPromptType === "confirm"
                                        || root.bluetoothPromptType === "authorize"
                                        || root.bluetoothPairInputValid()
                                    onTapped: root.respondBluetoothPairing(
                                        root.bluetoothPromptType === "confirm"
                                            || root.bluetoothPromptType === "authorize"
                                        ? "yes" : bluetoothPinInput.text)
                                }
                            }
                        }
                    }

                    Rectangle {
                        width: parent.width
                        height: 38
                        visible: root.pairedBluetoothDevices.length > 0
                        radius: Theme.styledRadius(12, Theme.radiusMedium)
                        color: pairedDevicesHover.hovered ? Theme.surfaceHover : "transparent"

                        Text {
                            anchors.left: parent.left
                            anchors.leftMargin: Theme.spaceMd
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Paired devices · " + root.pairedBluetoothDevices.length
                            color: Theme.text
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize(10)
                            font.weight: Theme.strongWeight
                        }
                        Text {
                            anchors.right: parent.right
                            anchors.rightMargin: Theme.spaceMd
                            anchors.verticalCenter: parent.verticalCenter
                            text: root.pairedDevicesExpanded ? "⌃" : "⌄"
                            color: Theme.textMuted
                            font.family: Theme.monoFamily
                            font.weight: Theme.bodyWeight
                            font.pixelSize: Theme.fontSize(10)
                        }
                        HoverHandler { id: pairedDevicesHover }
                        TapHandler {
                            onTapped: {
                                root.pairedDevicesExpanded = !root.pairedDevicesExpanded;
                                root.pendingBluetoothForgetAddress = "";
                            }
                        }
                    }

                    Column {
                        width: parent.width
                        visible: root.pairedDevicesExpanded
                        spacing: Theme.spaceXs
                        Repeater {
                            model: root.pairedBluetoothDevices
                            PairedBluetoothRow {
                                required property var modelData
                                width: bluetoothDeviceList.width
                                device: modelData
                                confirming: root.pendingBluetoothForgetAddress
                                    === String(modelData.address || "")
                                busy: root.pendingBluetoothAction === "forget"
                                    && root.pendingBluetoothDevice === modelData
                                connectionBusy: (root.pendingBluetoothAction === "connect"
                                        || root.pendingBluetoothAction === "pair-connect"
                                        || root.pendingBluetoothAction === "disconnect")
                                    && root.pendingBluetoothAddress
                                        === String(modelData.address || "")
                                onConnectionRequested: root.activateBluetoothDevice(modelData)
                                onForgetRequested: root.requestBluetoothForget(modelData)
                            }
                        }
                    }

                    Repeater {
                        model: root.bluetoothDevices

                        BluetoothDeviceRow {
                            required property var modelData
                            device: modelData
                            operationLabel: root.bluetoothOperationLabel(modelData)
                            onActivated: root.activateBluetoothDevice(modelData)
                            onOperationProgressed: root.bluetoothOperationProgressed(modelData)
                        }
                    }

                    Text {
                        width: parent.width
                        visible: root.bluetoothDevices.length === 0
                        horizontalAlignment: Text.AlignHCenter
                        text: root.bluetoothAdapter === null ? "No Bluetooth adapter found"
                            : !root.bluetoothAdapter.enabled ? "Turn on Bluetooth to scan for devices"
                            : root.bluetoothAdapter.discovering ? "Looking for devices…"
                            : "No devices found"
                        color: Theme.textMuted
                        font.family: Theme.fontFamily
                        font.weight: Theme.bodyWeight
                        font.pixelSize: Theme.fontSize(11)
                        topPadding: Theme.spaceLg
                    }

                    Text {
                        width: parent.width
                        visible: root.bluetoothError.length > 0 || root.bluetoothMessage.length > 0
                        wrapMode: Text.Wrap
                        text: root.bluetoothError.length > 0
                            ? root.bluetoothError : root.bluetoothMessage
                        color: root.bluetoothError.length > 0 ? Theme.danger : Theme.sage
                        font.family: Theme.fontFamily
                        font.weight: Theme.bodyWeight
                        font.pixelSize: Theme.fontSize(10)
                    }
                }

                WheelHandler {
                    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                    onWheel: function(event) {
                        const delta = event.pixelDelta.y !== 0
                            ? event.pixelDelta.y
                            : event.angleDelta.y / 2;
                        const maximumY = Math.max(0, bluetoothDeviceFlickable.contentHeight
                            - bluetoothDeviceFlickable.height);
                        bluetoothDeviceFlickable.contentY = Math.max(0,
                            Math.min(bluetoothDeviceFlickable.contentY - delta, maximumY));
                        event.accepted = true;
                    }
                }
            }
        }

        Column {
            id: sessionPage
            anchors.fill: parent
            anchors.margins: Theme.spaceLg
            spacing: Theme.spaceMd
            visible: root.page === "session"

            Item {
                width: parent.width
                height: 34

                Rectangle {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    width: 30
                    height: 30
                    radius: Theme.styledRadius(10, Theme.radiusSmall)
                    color: sessionBackHover.hovered ? Theme.surfaceHover : "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: "‹"
                        color: Theme.textMuted
                        font.family: Theme.fontFamily
                        font.weight: Theme.bodyWeight
                        font.pixelSize: Theme.fontSize(20)
                    }

                    HoverHandler { id: sessionBackHover }
                    TapHandler {
                        onTapped: {
                            if (root.sessionAction.length > 0) {
                                root.sessionAction = "";
                                root.sessionError = "";
                            } else {
                                root.closeSessionPage();
                            }
                        }
                    }
                }

                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: 42
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.sessionAction.length > 0
                        ? root.sessionActionLabel(root.sessionAction)
                        : "Power"
                    color: Theme.text
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize(15)
                    font.weight: Theme.strongWeight
                }
            }

            Column {
                width: parent.width
                spacing: Theme.spaceXs
                visible: root.sessionAction.length === 0

                Repeater {
                    model: [
                        { "action": "suspend", "label": "Suspend", "detail": "Pause this computer" },
                        { "action": "reboot", "label": "Restart", "detail": "Restart the operating system" },
                        { "action": "poweroff", "label": "Shut down", "detail": "Turn off this computer" }
                    ]

                    Rectangle {
                        id: sessionChoice
                        required property var modelData
                        width: 270
                        height: 48
                        radius: Theme.styledRadius(12, Theme.radiusMedium)
                        color: sessionChoiceHover.hovered ? Theme.surfaceHover : "transparent"

                        Column {
                            anchors.left: parent.left
                            anchors.leftMargin: Theme.spaceMd
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 2

                            Text {
                                text: sessionChoice.modelData.label
                                color: sessionChoice.modelData.action === "poweroff" ? Theme.danger : Theme.text
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSize(12)
                                font.weight: Theme.strongWeight
                            }

                            Text {
                                text: sessionChoice.modelData.detail
                                color: Theme.textMuted
                                font.family: Theme.fontFamily
                                font.weight: Theme.bodyWeight
                                font.pixelSize: Theme.fontSize(10)
                            }
                        }

                        Text {
                            anchors.right: parent.right
                            anchors.rightMargin: Theme.spaceMd
                            anchors.verticalCenter: parent.verticalCenter
                            text: "›"
                            color: Theme.textMuted
                            font.family: Theme.monoFamily
                            font.weight: Theme.bodyWeight
                            font.pixelSize: Theme.fontSize(14)
                        }

                        HoverHandler { id: sessionChoiceHover }
                        TapHandler {
                            onTapped: {
                                root.sessionAction = sessionChoice.modelData.action;
                                root.sessionError = "";
                            }
                        }
                    }
                }
            }

            Column {
                width: parent.width
                spacing: Theme.spaceMd
                visible: root.sessionAction.length > 0

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    text: root.sessionAction === "suspend"
                        ? "Suspend this computer now?"
                        : root.sessionActionLabel(root.sessionAction) + " now? Unsaved work may be lost."
                    color: Theme.text
                    font.family: Theme.fontFamily
                    font.weight: Theme.bodyWeight
                    font.pixelSize: Theme.fontSize(13)
                }

                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: Theme.spaceSm

                    Repeater {
                        model: [
                            { "label": "cancel", "confirm": false },
                            { "label": "confirm", "confirm": true }
                        ]

                        Rectangle {
                            id: confirmationButton
                            required property var modelData
                            width: 92
                            height: 34
                            radius: Theme.styledRadius(11, Theme.radiusSmall)
                            color: modelData.confirm ? Theme.accent : confirmationHover.hovered
                                ? Theme.surfaceHover : Theme.surface
                            opacity: sessionCommand.running ? 0.5 : 1

                            Text {
                                anchors.centerIn: parent
                                text: confirmationButton.modelData.label
                                color: confirmationButton.modelData.confirm ? Theme.background : Theme.textMuted
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSize(10)
                                font.weight: Theme.strongWeight
                            }

                            HoverHandler { id: confirmationHover }
                            TapHandler {
                                enabled: !sessionCommand.running
                                onTapped: {
                                    if (confirmationButton.modelData.confirm)
                                        root.executeSessionAction();
                                    else
                                        root.closeSessionPage();
                                }
                            }
                        }
                    }
                }

                Text {
                    width: parent.width
                    visible: sessionCommand.running
                    horizontalAlignment: Text.AlignHCenter
                    text: "Working…"
                    color: Theme.textMuted
                    font.family: Theme.fontFamily
                    font.weight: Theme.bodyWeight
                    font.pixelSize: Theme.fontSize(10)
                }

                Text {
                    width: parent.width
                    visible: root.sessionError.length > 0
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    text: root.sessionError
                    color: Theme.danger
                    font.family: Theme.fontFamily
                    font.weight: Theme.bodyWeight
                    font.pixelSize: Theme.fontSize(10)
                }
            }
        }
    }
}
