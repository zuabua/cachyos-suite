pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import Quickshell.Io
import "../theme"

Item {
    id: root

    required property string helperPath
    property string deviceName: ""
    property var network: null
    property string auth: "password"
    property string securityMode: "wpa-eap"
    property string eap: "peap"
    property string inner: "mschapv2"
    property bool systemCa: true
    property bool remember: true
    property bool busy: enterpriseProcess.running
    property string error: ""
    property string pendingPayload: ""

    signal backRequested()
    signal connectionAccepted(string networkName)

    function reset(networkValue, securityValue) {
        root.network = networkValue;
        root.securityMode = securityValue === "suite-b-192" ? securityValue : "wpa-eap";
        root.auth = root.securityMode === "suite-b-192" ? "tls" : "password";
        root.eap = "peap";
        root.inner = "mschapv2";
        root.systemCa = true;
        root.remember = true;
        root.error = "";
        identityField.text = "";
        anonymousField.text = "";
        domainField.text = "";
        passwordField.text = "";
        caField.text = "";
        clientCertField.text = "";
        privateKeyField.text = "";
        keyPasswordField.text = "";
    }

    function cancel() {
        passwordField.text = "";
        keyPasswordField.text = "";
        root.pendingPayload = "";
        root.error = "";
    }

    function submit() {
        if (root.busy || root.network === null)
            return;
        const ssid = String(root.network.name || "").trim();
        if (ssid.length === 0 || identityField.text.trim().length === 0) {
            root.error = "Network name and identity are required.";
            return;
        }
        if (root.auth === "password" && passwordField.text.length === 0) {
            root.error = "Enter the account password.";
            return;
        }
        if (!root.systemCa && caField.text.trim().length === 0) {
            root.error = "Choose a CA certificate or use the system certificates.";
            return;
        }
        if (root.auth === "tls" && privateKeyField.text.trim().length === 0) {
            root.error = "A private key is required for EAP-TLS.";
            return;
        }
        root.error = "";
        root.pendingPayload = JSON.stringify({
            ssid: ssid,
            device: root.deviceName,
            auth: root.auth,
            security: root.securityMode,
            eap: root.auth === "tls" ? "tls" : root.eap,
            inner: root.inner,
            identity: identityField.text,
            anonymous_identity: anonymousField.text,
            password: passwordField.text,
            system_ca: root.systemCa,
            ca_cert: caField.text,
            domain: domainField.text,
            client_cert: clientCertField.text,
            private_key: privateKeyField.text,
            private_key_password: keyPasswordField.text,
            remember: root.remember
        });
        enterpriseProcess.exec([root.helperPath, "enterprise-connect"]);
    }

    Process {
        id: enterpriseProcess
        stdinEnabled: true
        onStarted: {
            write(root.pendingPayload + "\n");
            root.pendingPayload = "";
            passwordField.text = "";
            keyPasswordField.text = "";
        }
        stdout: StdioCollector {
            id: enterpriseStdout
            onStreamFinished: {
                try {
                    const value = JSON.parse(text || "{}");
                    if (value.valid === true)
                        root.connectionAccepted(String((value.profile || {}).ssid || "enterprise network"));
                } catch (exception) {
                    root.error = "NetworkManager returned an unreadable response.";
                }
            }
        }
        stderr: StdioCollector {
            onStreamFinished: {
                const message = text.trim().replace(/^cozy-network:\s*/, "");
                if (message.length > 0)
                    root.error = message;
            }
        }
        onExited: function(exitCode) {
            if (exitCode !== 0 && root.error.length === 0)
                root.error = "NetworkManager could not create the enterprise profile.";
        }
    }

    Column {
        anchors.fill: parent
        spacing: Theme.spaceSm

        Item {
            width: parent.width
            height: 38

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
                TapHandler { onTapped: root.backRequested() }
            }

            Column {
                anchors.left: parent.left
                anchors.leftMargin: 42
                anchors.verticalCenter: parent.verticalCenter
                spacing: 1
                Text {
                    text: root.network !== null ? String(root.network.name || "Enterprise Wi-Fi") : "Enterprise Wi-Fi"
                    color: Theme.text
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize(14)
                    font.weight: Theme.strongWeight
                    elide: Text.ElideRight
                    width: 190
                }
                Text {
                    text: "802.1X sign-in"
                    color: Theme.textMuted
                    font.family: Theme.fontFamily
                    font.weight: Theme.bodyWeight
                    font.pixelSize: Theme.fontSize(9)
                }
            }
        }

        Flickable {
            id: formFlickable
            width: parent.width
            height: parent.height - 38 - Theme.spaceSm - 38
            contentWidth: width
            contentHeight: formColumn.height
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded; width: 5 }

            Column {
                id: formColumn
                width: parent.width
                spacing: Theme.spaceXs

                Text {
                    width: parent.width
                    text: "Ask your organization which method and certificate settings to use."
                    wrapMode: Text.Wrap
                    color: Theme.textMuted
                    font.family: Theme.fontFamily
                    font.weight: Theme.bodyWeight
                    font.pixelSize: Theme.fontSize(9)
                    bottomPadding: 4
                }

                Row {
                    width: parent.width
                    spacing: Theme.spaceXs
                    Repeater {
                        model: [{value: "password", label: "Password"}, {value: "tls", label: "Certificate"}]
                        Rectangle {
                            required property var modelData
                            width: (formColumn.width - Theme.spaceXs) / 2
                            height: 30
                            radius: Theme.styledRadius(10, Theme.radiusSmall)
                            opacity: root.securityMode === "suite-b-192"
                                && modelData.value === "password" ? 0.4 : 1
                            color: root.auth === modelData.value ? Theme.accentSoft : Theme.surface
                            border.width: 1
                            border.color: root.auth === modelData.value ? Theme.accentBorder : Theme.border
                            Text {
                                anchors.centerIn: parent
                                text: modelData.label
                                color: root.auth === modelData.value ? Theme.accent : Theme.textMuted
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSize(9)
                                font.weight: Theme.strongWeight
                            }
                            TapHandler {
                                enabled: root.securityMode !== "suite-b-192"
                                    || modelData.value === "tls"
                                onTapped: root.auth = modelData.value
                            }
                        }
                    }
                }

                Row {
                    width: parent.width
                    visible: root.auth === "password"
                    spacing: Theme.spaceXs
                    Repeater {
                        model: ["PEAP", "TTLS"]
                        Rectangle {
                            required property string modelData
                            width: (formColumn.width - Theme.spaceXs) / 2
                            height: 28
                            radius: Theme.styledRadius(9, Theme.radiusSmall)
                            color: root.eap === modelData.toLowerCase() ? Theme.surfaceHover : "transparent"
                            Text {
                                anchors.centerIn: parent
                                text: modelData
                                color: root.eap === modelData.toLowerCase() ? Theme.text : Theme.textMuted
                                font.family: Theme.monoFamily
                                font.weight: Theme.bodyWeight
                                font.pixelSize: Theme.fontSize(9)
                            }
                            TapHandler {
                                onTapped: {
                                    root.eap = modelData.toLowerCase();
                                    if (root.eap === "peap") root.inner = "mschapv2";
                                }
                            }
                        }
                    }
                }

                EnterpriseWifiField { id: identityField; width: parent.width; label: "IDENTITY"; placeholder: "name@example.org"; onAccepted: root.submit() }
                EnterpriseWifiField { id: anonymousField; width: parent.width; label: "ANONYMOUS IDENTITY · OPTIONAL"; placeholder: "anonymous@example.org" }
                EnterpriseWifiField { id: passwordField; width: parent.width; visible: root.auth === "password"; label: "PASSWORD"; placeholder: "Account password"; echoMode: TextInput.Password; onAccepted: root.submit() }

                Row {
                    width: parent.width
                    visible: root.auth === "password" && root.eap === "ttls"
                    spacing: Theme.spaceXs
                    Repeater {
                        model: ["PAP", "MSCHAPv2"]
                        Rectangle {
                            required property string modelData
                            width: (formColumn.width - Theme.spaceXs) / 2
                            height: 28
                            radius: Theme.styledRadius(9, Theme.radiusSmall)
                            color: root.inner === modelData.toLowerCase() ? Theme.surfaceHover : "transparent"
                            Text { anchors.centerIn: parent; text: modelData; color: root.inner === modelData.toLowerCase() ? Theme.text : Theme.textMuted; font.family: Theme.monoFamily; font.weight: Theme.bodyWeight; font.pixelSize: Theme.fontSize(8) }
                            TapHandler { onTapped: root.inner = modelData.toLowerCase() }
                        }
                    }
                }

                EnterpriseWifiField { id: domainField; width: parent.width; label: "SERVER DOMAIN · RECOMMENDED"; placeholder: "wifi.example.org" }

                Rectangle {
                    width: parent.width
                    height: 34
                    radius: Theme.styledRadius(10, Theme.radiusSmall)
                    color: systemCaHover.hovered ? Theme.surfaceHover : Theme.surface
                    border.width: 1
                    border.color: Theme.border
                    Text { anchors.left: parent.left; anchors.leftMargin: Theme.spaceMd; anchors.verticalCenter: parent.verticalCenter; text: "Use system CA certificates"; color: Theme.text; font.family: Theme.fontFamily; font.weight: Theme.bodyWeight; font.pixelSize: Theme.fontSize(9) }
                    Text { anchors.right: parent.right; anchors.rightMargin: Theme.spaceMd; anchors.verticalCenter: parent.verticalCenter; text: root.systemCa ? "on" : "off"; color: root.systemCa ? Theme.accent : Theme.textMuted; font.family: Theme.monoFamily; font.weight: Theme.bodyWeight; font.pixelSize: Theme.fontSize(9) }
                    HoverHandler { id: systemCaHover }
                    TapHandler { onTapped: root.systemCa = !root.systemCa }
                }
                EnterpriseWifiField { id: caField; width: parent.width; visible: !root.systemCa; label: "CA CERTIFICATE PATH"; placeholder: "/absolute/path/to/ca.pem" }
                EnterpriseWifiField { id: clientCertField; width: parent.width; visible: root.auth === "tls"; label: "CLIENT CERTIFICATE · OPTIONAL FOR PKCS#12"; placeholder: "/absolute/path/to/client.pem" }
                EnterpriseWifiField { id: privateKeyField; width: parent.width; visible: root.auth === "tls"; label: "PRIVATE KEY OR PKCS#12 PATH"; placeholder: "/absolute/path/to/client.key" }
                EnterpriseWifiField { id: keyPasswordField; width: parent.width; visible: root.auth === "tls"; label: "PRIVATE KEY PASSWORD · OPTIONAL"; placeholder: "Key password"; echoMode: TextInput.Password; onAccepted: root.submit() }

                Rectangle {
                    width: parent.width
                    height: 34
                    radius: Theme.styledRadius(10, Theme.radiusSmall)
                    color: rememberHover.hovered ? Theme.surfaceHover : Theme.surface
                    border.width: 1
                    border.color: Theme.border
                    Text { anchors.left: parent.left; anchors.leftMargin: Theme.spaceMd; anchors.verticalCenter: parent.verticalCenter; text: "Remember secret"; color: Theme.text; font.family: Theme.fontFamily; font.weight: Theme.bodyWeight; font.pixelSize: Theme.fontSize(9) }
                    Text { anchors.right: parent.right; anchors.rightMargin: Theme.spaceMd; anchors.verticalCenter: parent.verticalCenter; text: root.remember ? "on" : "ask each time"; color: root.remember ? Theme.accent : Theme.textMuted; font.family: Theme.monoFamily; font.weight: Theme.bodyWeight; font.pixelSize: Theme.fontSize(8) }
                    HoverHandler { id: rememberHover }
                    TapHandler { onTapped: root.remember = !root.remember }
                }

                Text {
                    width: parent.width
                    visible: root.error.length > 0
                    text: root.error
                    wrapMode: Text.Wrap
                    color: Theme.danger
                    font.family: Theme.fontFamily
                    font.weight: Theme.bodyWeight
                    font.pixelSize: Theme.fontSize(9)
                    topPadding: 3
                }
            }

            WheelHandler {
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                onWheel: function(event) {
                    const delta = event.pixelDelta.y !== 0 ? event.pixelDelta.y : event.angleDelta.y / 2;
                    const maximumY = Math.max(0, formFlickable.contentHeight - formFlickable.height);
                    formFlickable.contentY = Math.max(0, Math.min(formFlickable.contentY - delta, maximumY));
                    event.accepted = true;
                }
            }
        }

        Rectangle {
            width: parent.width
            height: 38
            radius: Theme.styledRadius(11, Theme.radiusSmall)
            color: root.busy ? Theme.surfaceHover : Theme.accent
            opacity: root.busy ? 0.65 : 1
            Text {
                anchors.centerIn: parent
                text: root.busy ? "asking NetworkManager…" : "connect securely"
                color: root.busy ? Theme.textMuted : Theme.background
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize(10)
                font.weight: Theme.strongWeight
            }
            TapHandler { enabled: !root.busy; onTapped: root.submit() }
        }
    }
}
