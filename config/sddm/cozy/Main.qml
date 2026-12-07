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
    readonly property int sessionIndex: sessionModel.lastIndex
    property bool authenticating: false
    property string statusText: ""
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
            date.text = Qt.formatDateTime(new Date(), "dddd d MMMM")
        }
    }

    Timer {
        id: powerConfirmation
        interval: 5000
        onTriggered: {
            root.pendingPowerAction = ""
            if (!root.authenticating) {
                root.statusColor = root.mutedColor
                root.statusText = ""
            }
        }
    }

    Keys.onEscapePressed: {
        password.text = ""
        pendingPowerAction = ""
        statusColor = mutedColor
        statusText = ""
    }

    // Shown until the picture loads, and whenever there is none.
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.lighter(config.Background || "#171416", 1.5) }
            GradientStop { position: 1.0; color: config.Background || "#171416" }
        }
    }

    // The installer blurs and darkens the desktop wallpaper into this file, so
    // the greeter needs no shader effects of its own.
    Image {
        anchors.fill: parent
        source: "background.jpg"
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        opacity: status === Image.Ready ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 500 } }
    }

    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: -125
        spacing: 0

        Text {
            id: clock
            anchors.horizontalCenter: parent.horizontalCenter
            color: root.textColor
            font.family: root.fontFamily
            font.pixelSize: 146
            font.weight: Font.Bold
            font.letterSpacing: -2
        }

        Text {
            id: date
            anchors.horizontalCenter: parent.horizontalCenter
            color: root.textColor
            opacity: 0.85
            font.family: root.fontFamily
            font.pixelSize: 22
        }
    }

    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.verticalCenter
        anchors.topMargin: 24
        spacing: 10

        QQC2.TextField {
            id: username
            anchors.horizontalCenter: parent.horizontalCenter
            width: 320
            height: 36
            text: userModel.lastUser
            placeholderText: "Username"
            horizontalAlignment: TextInput.AlignHCenter
            color: activeFocus ? root.textColor : root.mutedColor
            placeholderTextColor: root.mutedColor
            selectionColor: root.accentColor
            selectedTextColor: root.color
            font.family: root.fontFamily
            font.pixelSize: 15
            background: Rectangle {
                radius: root.radiusMedium
                color: "transparent"
                border.width: username.activeFocus ? 1 : 0
                border.color: root.borderColor
            }
            KeyNavigation.tab: password
            onAccepted: password.forceActiveFocus()
        }

        QQC2.TextField {
            id: password
            anchors.horizontalCenter: parent.horizontalCenter
            width: 320
            height: 54
            placeholderText: "Password"
            echoMode: TextInput.Password
            passwordCharacter: "●"
            horizontalAlignment: TextInput.AlignHCenter
            color: root.textColor
            placeholderTextColor: root.mutedColor
            selectionColor: root.accentColor
            selectedTextColor: root.color
            font.family: root.fontFamily
            font.pixelSize: 16
            leftPadding: 54
            rightPadding: 54
            enabled: !root.authenticating
            background: Rectangle {
                radius: Math.max(root.radiusLarge, height / 2)
                color: Qt.rgba(root.surface.r, root.surface.g, root.surface.b, 0.78)
                border.width: root.borderWidth
                border.color: password.activeFocus ? root.accentColor : root.borderColor

                Rectangle {
                    anchors.top: parent.top
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 200
                    height: 2
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: "transparent" }
                        GradientStop { position: 0.5; color: root.accentColor }
                        GradientStop { position: 1; color: "transparent" }
                    }
                }
            }
            KeyNavigation.backtab: username
            KeyNavigation.tab: loginButton
            onAccepted: root.attemptLogin()

            QQC2.Button {
                id: loginButton
                anchors.right: parent.right
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                width: 38
                height: 38
                text: root.authenticating ? "…" : "→"
                enabled: username.text.length > 0 && !root.authenticating
                font.family: root.fontFamily
                font.pixelSize: 18
                contentItem: Text {
                    text: loginButton.text
                    color: root.color
                    font: loginButton.font
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
                background: Rectangle {
                    radius: width / 2
                    color: loginButton.down ? Qt.darker(root.accentColor, 1.2) : root.accentColor
                    border.width: loginButton.activeFocus ? 2 : 0
                    border.color: root.textColor
                    opacity: loginButton.enabled ? 1 : 0.45
                }
                KeyNavigation.backtab: password
                KeyNavigation.tab: username
                onClicked: root.attemptLogin()
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            height: 20
            text: keyboard.capsLock && root.statusText.length === 0 ? "Caps Lock is on" : root.statusText
            color: root.statusColor
            font.family: root.fontFamily
            font.pixelSize: 13
        }
    }

    Row {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 24
        spacing: 8

        PowerButton {
            visible: sddm.canReboot
            text: root.pendingPowerAction === "restart" ? "Confirm restart" : "Restart"
            onClicked: root.requestPower("restart")
        }

        PowerButton {
            visible: sddm.canPowerOff
            text: root.pendingPowerAction === "shutdown" ? "Confirm power off" : "Power off"
            onClicked: root.requestPower("shutdown")
        }
    }

    component PowerButton: QQC2.Button {
        id: powerButton
        leftPadding: 16
        rightPadding: 16
        topPadding: 9
        bottomPadding: 9
        font.family: root.fontFamily
        font.pixelSize: 13
        contentItem: Text {
            text: powerButton.text
            color: root.textColor
            opacity: 0.8
            font: powerButton.font
        }
        background: Rectangle {
            radius: root.radiusMedium
            color: Qt.rgba(root.surface.r, root.surface.g, root.surface.b,
                powerButton.down || powerButton.hovered ? 0.85 : 0.5)
            border.width: powerButton.activeFocus ? 1 : 0
            border.color: root.accentColor
        }
    }

    Text {
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.margins: 32
        text: sddm.hostName
        color: root.mutedColor
        opacity: 0.7
        font.family: root.fontFamily
        font.pixelSize: 13
    }

    Component.onCompleted: {
        if (username.text.length === 0)
            username.forceActiveFocus()
        else
            password.forceActiveFocus()
    }
}
