import QtQuick 2.15
import QtQuick.Controls 2.15 as QQC2
import QtQuick.Layouts 1.15
import SddmComponents 2.0

Rectangle {
    id: root

    width: 1920
    height: 1080
    color: config.Background || "#171416"

    readonly property color surface: config.Surface || "#e62b2528"
    readonly property color surfaceRaised: config.SurfaceRaised || "#f23a3235"
    readonly property color borderColor: config.Border || "#8f7777"
    readonly property color textColor: config.Text || "#f3e9dc"
    readonly property color mutedColor: config.TextMuted || "#b9aaa0"
    readonly property color accentColor: config.Accent || "#d08b68"
    readonly property color sageColor: config.Sage || "#9caf88"
    readonly property color dangerColor: config.Danger || "#d47772"
    readonly property string fontFamily: config.Font || "Fira Sans"
    readonly property string monoFamily: config.MonoFont || "FiraCode Nerd Font"
    readonly property int radiusSmall: Number(config.RadiusSmall || 10)
    readonly property int radiusMedium: Number(config.RadiusMedium || 16)
    readonly property int radiusLarge: Number(config.RadiusLarge || 24)
    readonly property int borderWidth: Number(config.BorderWidth || 1)
    readonly property bool angular: String(config.Angular || "false") === "true"
    readonly property color cardColor: angular
        ? Qt.rgba(surface.r, surface.g, surface.b, 1) : surface
    readonly property color fieldColor: angular
        ? Qt.rgba(surfaceRaised.r, surfaceRaised.g, surfaceRaised.b, 1) : surfaceRaised
    readonly property int sessionIndex: sessionModel.lastIndex
    property bool authenticating: false
    property string statusText: "Enter your password to continue"
    property color statusColor: mutedColor
    property string pendingPowerAction: ""

    function attemptLogin() {
        if (username.text.length === 0 || authenticating)
            return

        pendingPowerAction = ""
        authenticating = true
        statusColor = sageColor
        statusText = "Checking…"
        sddm.login(username.text, password.text, sessionIndex)
    }

    function requestPower(action) {
        if (pendingPowerAction === action) {
            if (action === "shutdown")
                sddm.powerOff()
            else
                sddm.reboot()
            return
        }

        pendingPowerAction = action
        statusColor = accentColor
        statusText = "Press " + (action === "shutdown" ? "Power off" : "Restart") + " again to confirm"
        powerConfirmation.restart()
    }

    TextConstants { id: textConstants }

    Connections {
        target: sddm

        function onLoginSucceeded() {
            root.statusColor = root.sageColor
            root.statusText = textConstants.loginSucceeded
        }

        function onLoginFailed() {
            root.authenticating = false
            root.statusColor = root.dangerColor
            root.statusText = textConstants.loginFailed
            password.text = ""
            password.forceActiveFocus()
        }

        function onInformationMessage(message) {
            root.authenticating = false
            root.statusColor = root.dangerColor
            root.statusText = message
        }
    }

    Timer {
        interval: 1000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: {
            clock.text = Qt.formatDateTime(new Date(), "HH:mm")
            date.text = Qt.formatDateTime(new Date(), "dddd, dd MMMM")
        }
    }

    Timer {
        id: powerConfirmation
        interval: 5000
        onTriggered: {
            root.pendingPowerAction = ""
            if (!root.authenticating) {
                root.statusColor = root.mutedColor
                root.statusText = "Enter your password to continue"
            }
        }
    }

    Keys.onEscapePressed: {
        password.text = ""
        pendingPowerAction = ""
        statusColor = mutedColor
        statusText = "Enter your password to continue"
    }

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: "#181417" }
            GradientStop { position: 0.48; color: "#21191d" }
            GradientStop { position: 1.0; color: "#13171a" }
        }
    }

    Rectangle {
        width: Math.max(420, root.width * 0.42)
        height: width
        radius: width / 2
        x: -width * 0.22
        y: root.height * 0.42
        color: "#214f362d"
        rotation: -12
        visible: !root.angular
    }

    Rectangle {
        width: Math.max(360, root.width * 0.34)
        height: width
        radius: width / 2
        x: root.width * 0.7
        y: -height * 0.28
        color: "#1943553d"
        visible: !root.angular
    }

    Rectangle {
        width: Math.max(260, root.width * 0.24)
        height: width
        radius: width / 2
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.height * 0.56
        color: "#123f493c"
        visible: !root.angular
    }

    // Still replaces the soft ambient circles with restrained architectural
    // planes. They keep the screen warm without fighting its square geometry.
    Rectangle {
        visible: root.angular
        width: Math.max(520, root.width * 0.38)
        height: Math.max(240, root.height * 0.3)
        x: -width * 0.24
        y: root.height * 0.58
        color: root.accentColor
        opacity: 0.075
        rotation: -8
    }

    Rectangle {
        visible: root.angular
        width: Math.max(440, root.width * 0.31)
        height: Math.max(180, root.height * 0.23)
        x: root.width * 0.78
        y: -height * 0.2
        color: root.sageColor
        opacity: 0.06
        rotation: -8
    }

    Rectangle {
        visible: root.angular
        width: 1
        height: root.height * 0.54
        anchors.left: parent.left
        anchors.leftMargin: Math.max(36, root.width * 0.055)
        anchors.verticalCenter: parent.verticalCenter
        color: root.borderColor
        opacity: 0.55
    }

    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: Math.max(44, root.height * 0.075)
        spacing: 2

        Text {
            id: clock
            anchors.horizontalCenter: parent.horizontalCenter
            color: root.textColor
            font.family: root.fontFamily
            font.pixelSize: Math.max(54, Math.min(76, root.height * 0.07))
            font.weight: root.angular ? Font.DemiBold : Font.Light
            font.letterSpacing: root.angular ? -1.5 : 0
        }

        Text {
            id: date
            anchors.horizontalCenter: parent.horizontalCenter
            color: root.mutedColor
            font.family: root.fontFamily
            font.pixelSize: 14
        }
    }

    Rectangle {
        id: card
        anchors.centerIn: parent
        width: Math.min(root.angular ? 500 : 460, root.width - 48)
        height: 300
        radius: root.radiusLarge
        color: root.cardColor
        border.width: root.borderWidth
        border.color: root.borderColor

        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            height: root.angular ? 3 : 2
            radius: root.radiusSmall
            color: root.accentColor
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 28
            spacing: 12

            Text {
                Layout.fillWidth: true
                text: "Welcome back"
                color: root.textColor
                font.family: root.fontFamily
                font.pixelSize: 24
                font.weight: Font.DemiBold
                horizontalAlignment: root.angular ? Text.AlignLeft : Text.AlignHCenter
            }

            Text {
                Layout.fillWidth: true
                text: sddm.hostName
                color: root.mutedColor
                font.family: root.monoFamily
                font.pixelSize: 10
                horizontalAlignment: root.angular ? Text.AlignLeft : Text.AlignHCenter
            }

            QQC2.TextField {
                id: username
                Layout.fillWidth: true
                Layout.preferredHeight: 46
                text: userModel.lastUser
                placeholderText: "Username"
                color: root.textColor
                placeholderTextColor: root.mutedColor
                selectionColor: root.accentColor
                selectedTextColor: root.textColor
                font.family: root.fontFamily
                font.pixelSize: 14
                leftPadding: 15
                rightPadding: 15
                background: Rectangle {
                    radius: root.radiusMedium
                    color: root.fieldColor
                    border.width: username.activeFocus ? 2 : 1
                    border.color: username.activeFocus ? root.accentColor : root.borderColor
                }
                KeyNavigation.tab: password
                onAccepted: password.forceActiveFocus()
            }

            QQC2.TextField {
                id: password
                Layout.fillWidth: true
                Layout.preferredHeight: 46
                placeholderText: "Password"
                echoMode: TextInput.Password
                passwordCharacter: "●"
                color: root.textColor
                placeholderTextColor: root.mutedColor
                selectionColor: root.accentColor
                selectedTextColor: root.textColor
                font.family: root.fontFamily
                font.pixelSize: 14
                leftPadding: 15
                rightPadding: 15
                enabled: !root.authenticating
                background: Rectangle {
                    radius: root.radiusMedium
                    color: root.fieldColor
                    border.width: password.activeFocus ? 2 : 1
                    border.color: password.activeFocus ? root.accentColor : root.borderColor
                }
                KeyNavigation.backtab: username
                KeyNavigation.tab: loginButton
                onAccepted: root.attemptLogin()
            }

            Text {
                Layout.fillWidth: true
                Layout.preferredHeight: 18
                text: root.statusText
                color: root.statusColor
                font.family: root.fontFamily
                font.pixelSize: 11
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
            }

            QQC2.Button {
                id: loginButton
                Layout.fillWidth: true
                Layout.preferredHeight: 46
                text: root.authenticating ? "Checking…" : "Sign in"
                enabled: username.text.length > 0 && !root.authenticating
                font.family: root.fontFamily
                font.pixelSize: 14
                font.weight: Font.DemiBold
                contentItem: Text {
                    text: loginButton.text
                    color: "#21191d"
                    font: loginButton.font
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
                background: Rectangle {
                    radius: root.radiusMedium
                    color: loginButton.down ? "#bd795b" : root.accentColor
                    opacity: loginButton.enabled ? 1 : 0.45
                }
                KeyNavigation.backtab: password
                KeyNavigation.tab: password
                onClicked: root.attemptLogin()
            }
        }
    }

    Row {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 24
        spacing: 8

        QQC2.Button {
            id: restartButton
            visible: sddm.canReboot
            text: root.pendingPowerAction === "restart" ? "Confirm restart" : "Restart"
            font.family: root.fontFamily
            contentItem: Text {
                text: restartButton.text
                color: root.mutedColor
                font: restartButton.font
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
            }
            background: Rectangle {
                radius: root.radiusSmall
                color: restartButton.down ? root.surfaceRaised : "transparent"
                border.width: root.borderWidth
                border.color: restartButton.activeFocus ? root.accentColor : root.borderColor
            }
            onClicked: root.requestPower("restart")
        }

        QQC2.Button {
            id: shutdownButton
            visible: sddm.canPowerOff
            text: root.pendingPowerAction === "shutdown" ? "Confirm power off" : "Power off"
            font.family: root.fontFamily
            contentItem: Text {
                text: shutdownButton.text
                color: root.mutedColor
                font: shutdownButton.font
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
            }
            background: Rectangle {
                radius: root.radiusSmall
                color: shutdownButton.down ? root.surfaceRaised : "transparent"
                border.width: root.borderWidth
                border.color: shutdownButton.activeFocus ? root.accentColor : root.borderColor
            }
            onClicked: root.requestPower("shutdown")
        }
    }

    Text {
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.margins: 26
        text: root.angular ? "COZY / A QUIET PLACE TO MAKE THINGS" : "a quiet place to make things"
        color: "#737d6f69"
        font.family: root.fontFamily
        font.pixelSize: 11
        font.letterSpacing: 1.2
    }

    Component.onCompleted: {
        if (username.text.length === 0)
            username.forceActiveFocus()
        else
            password.forceActiveFocus()
    }
}
