import QtQuick
import QtQuick.Controls
import "../theme"

Rectangle {
    id: root

    required property string label
    property string confirmationLabel: "confirm"
    property bool available: true
    property string unavailableReason: ""
    property bool armed: false
    property int timeout: 4000
    property color idleColor: "transparent"
    property color hoverColor: Theme.surfaceHover
    property color armedColor: Theme.accentSoft
    property color idleTextColor: Theme.textMuted
    property color armedTextColor: Theme.danger
    signal confirmed()

    function request() {
        if (!root.available)
            return;
        if (!root.armed) {
            root.armed = true;
            confirmationTimer.restart();
            return;
        }
        root.reset();
        root.confirmed();
    }

    function reset() {
        confirmationTimer.stop();
        root.armed = false;
    }

    implicitWidth: actionLabel.implicitWidth + Theme.spaceLg
    implicitHeight: 24
    radius: Theme.styledRadius(9, Theme.radiusSmall)
    color: armed ? armedColor : actionHover.hovered || activeFocus ? hoverColor : idleColor
    border.width: activeFocus ? 2 : 0
    border.color: Theme.accentBorder
    opacity: available ? 1 : 0.45
    activeFocusOnTab: available

    Accessible.role: Accessible.Button
    Accessible.name: armed ? confirmationLabel : label
    Accessible.description: !available ? unavailableReason
        : armed ? "Press again to confirm" : "Requires confirmation"
    Accessible.onPressAction: root.request()

    Text {
        id: actionLabel
        anchors.centerIn: parent
        text: root.armed ? root.confirmationLabel : root.label
        color: root.armed ? root.armedTextColor : root.idleTextColor
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize(9)
        font.weight: Theme.strongWeight
    }

    HoverHandler { id: actionHover }
    TapHandler {
        enabled: root.available
        onTapped: root.request()
    }
    Keys.onPressed: function(event) {
        if (root.available && (event.key === Qt.Key_Return || event.key === Qt.Key_Enter
                || event.key === Qt.Key_Space)) {
            root.request();
            event.accepted = true;
        } else if (event.key === Qt.Key_Escape && root.armed) {
            root.reset();
            event.accepted = true;
        }
    }
    ToolTip.visible: actionHover.hovered && !root.available
        && root.unavailableReason.length > 0
    ToolTip.delay: 450
    ToolTip.text: root.unavailableReason
    Timer {
        id: confirmationTimer
        interval: root.timeout
        onTriggered: root.armed = false
    }
}
