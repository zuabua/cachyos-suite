import QtQuick
import QtQuick.Controls
import "../theme"

Rectangle {
    id: root

    required property string label
    property string detail: ""
    property bool selected: false
    property bool available: true
    property string unavailableReason: ""
    signal chosen()

    implicitWidth: 112
    implicitHeight: detail.length > 0 ? 54 : 34
    radius: Theme.styledRadius(12, Theme.radiusMedium)
    color: selected ? Theme.accentSoft
        : buttonHover.hovered || activeFocus ? Theme.surfaceHover : Theme.surface
    border.width: activeFocus ? 2 : 1
    border.color: selected || activeFocus ? Theme.accentBorder : Theme.border
    opacity: available ? 1 : 0.45
    activeFocusOnTab: available

    Accessible.role: Accessible.Button
    Accessible.name: detail.length > 0 ? label + ", " + detail : label
    Accessible.description: !available
        ? (unavailableReason.length > 0 ? unavailableReason : detail) : detail
    Accessible.onPressAction: if (root.available) root.chosen()

    Column {
        anchors.centerIn: parent
        spacing: 2

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.label
            color: root.selected ? Theme.accent : Theme.text
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize(10)
            font.weight: Theme.strongWeight
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: root.detail.length > 0
            text: root.detail
            color: Theme.textMuted
            font.family: Theme.fontFamily
            font.weight: Theme.bodyWeight
            font.pixelSize: Theme.fontSize(8)
        }
    }

    HoverHandler { id: buttonHover }
    TapHandler {
        enabled: root.available
        onTapped: root.chosen()
    }
    Keys.onPressed: function(event) {
        if (root.available && (event.key === Qt.Key_Return || event.key === Qt.Key_Enter
                || event.key === Qt.Key_Space)) {
            root.chosen();
            event.accepted = true;
        }
    }
    ToolTip.visible: buttonHover.hovered && !root.available
        && (root.unavailableReason.length > 0 || root.detail.length > 0)
    ToolTip.delay: 450
    ToolTip.text: root.unavailableReason.length > 0 ? root.unavailableReason : root.detail
}
