import QtQuick
import QtQuick.Controls
import "../theme"

Rectangle {
    id: root

    required property string title
    property string description: ""
    property bool checked: false
    property bool available: true
    property string unavailableReason: ""
    signal toggled(bool checked)

    implicitWidth: 580
    implicitHeight: 50
    radius: Theme.styledRadius(10, Theme.radiusSmall)
    color: hover.hovered || activeFocus ? Theme.withAlpha(Theme.surfaceHover, "72") : "transparent"
    border.width: activeFocus ? 2 : 0
    border.color: Theme.accentBorder
    opacity: available ? 1 : 0.45
    activeFocusOnTab: available

    Accessible.role: Accessible.CheckBox
    Accessible.name: root.title
    Accessible.description: !root.available && root.unavailableReason.length > 0
        ? root.unavailableReason : root.description
    Accessible.checkable: true
    Accessible.checked: root.checked
    Accessible.onToggleAction: if (root.available) root.toggled(!root.checked)

    Column {
        anchors.left: parent.left
        anchors.right: switchTrack.left
        anchors.rightMargin: Theme.spaceLg
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Text {
            width: parent.width
            text: root.title
            color: Theme.text
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize(11)
            font.weight: Theme.strongWeight
            elide: Text.ElideRight
        }

        Text {
            width: parent.width
            visible: root.description.length > 0
            text: root.description
            color: Theme.textMuted
            font.family: Theme.fontFamily
            font.weight: Theme.bodyWeight
            font.pixelSize: Theme.fontSize(9)
            elide: Text.ElideRight
        }
    }

    Rectangle {
        id: switchTrack
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: 42
        height: 24
        radius: 12
        color: root.checked ? Theme.accent : Theme.surfaceHover
        border.width: 1
        border.color: root.checked ? Theme.accentBorder : Theme.border

        Rectangle {
            width: 18
            height: 18
            radius: 9
            anchors.verticalCenter: parent.verticalCenter
            x: root.checked ? parent.width - width - 3 : 3
            color: root.checked ? Theme.background : Theme.textMuted
            Behavior on x { NumberAnimation { duration: Theme.animationFast } }
        }
    }

    HoverHandler { id: hover }
    TapHandler {
        enabled: root.available
        onTapped: root.toggled(!root.checked)
    }
    Keys.onPressed: function(event) {
        if (root.available && (event.key === Qt.Key_Return || event.key === Qt.Key_Enter
                || event.key === Qt.Key_Space)) {
            root.toggled(!root.checked);
            event.accepted = true;
        }
    }
    ToolTip.visible: hover.hovered && !root.available
        && (root.unavailableReason.length > 0 || root.description.length > 0)
    ToolTip.delay: 450
    ToolTip.text: root.unavailableReason.length > 0
        ? root.unavailableReason : root.description
}
