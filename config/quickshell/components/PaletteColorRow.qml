import QtQuick
import QtQuick.Controls
import QtQuick.Dialogs
import "../theme"

Rectangle {
    id: root

    required property string roleName
    required property string label
    required property string colorValue
    property string baseColor: ""
    property bool overridden: false
    property bool available: true
    signal colorRequested(string color)
    signal resetRequested()

    function validHex(value) {
        return /^#[0-9a-fA-F]{6}$/.test(String(value || ""));
    }

    function normalizedDialogColor(value) {
        const text = String(value || "").toLowerCase();
        if (/^#[0-9a-f]{8}$/.test(text))
            return "#" + text.substring(3);
        return text;
    }

    width: 286
    height: 48
    radius: Theme.styledRadius(11, Theme.radiusSmall)
    color: Theme.surfaceRaised
    border.width: root.overridden ? 1 : Theme.borderWidth
    border.color: root.overridden ? Theme.accentBorder : Theme.border
    opacity: root.available ? 1 : 0.55

    Rectangle {
        id: swatch
        anchors.left: parent.left
        anchors.leftMargin: Theme.spaceSm
        anchors.verticalCenter: parent.verticalCenter
        width: 30
        height: 30
        radius: Theme.styledRadius(9, Theme.radiusSmall)
        color: root.validHex(hexInput.text) ? hexInput.text : root.colorValue
        border.width: activeFocus ? 2 : 1
        border.color: activeFocus ? Theme.accentBorder : Theme.border
        activeFocusOnTab: root.available

        Accessible.role: Accessible.Button
        Accessible.name: "Choose " + root.label.toLowerCase() + " color"
        Accessible.description: root.colorValue
        Accessible.onPressAction: if (root.available) {
            colorDialog.selectedColor = root.colorValue;
            colorDialog.open();
        }

        TapHandler {
            enabled: root.available
            onTapped: {
                colorDialog.selectedColor = root.colorValue;
                colorDialog.open();
            }
        }
        Keys.onPressed: function(event) {
            if (root.available && (event.key === Qt.Key_Return || event.key === Qt.Key_Enter
                    || event.key === Qt.Key_Space)) {
                colorDialog.selectedColor = root.colorValue;
                colorDialog.open();
                event.accepted = true;
            }
        }
    }

    Column {
        anchors.left: swatch.right
        anchors.leftMargin: Theme.spaceSm
        anchors.verticalCenter: parent.verticalCenter
        spacing: 1

        Text {
            text: root.label + (root.overridden ? "  · edited" : "")
            color: root.overridden ? Theme.accent : Theme.text
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize(10)
            font.weight: Theme.strongWeight
        }

        TextInput {
            id: hexInput
            width: 94
            text: root.colorValue
            color: root.validHex(text) ? Theme.textMuted : Theme.danger
            selectionColor: Theme.accent
            selectedTextColor: Theme.background
            font.family: Theme.monoFamily
            font.weight: Theme.bodyWeight
            font.pixelSize: Theme.fontSize(10)
            maximumLength: 7
            selectByMouse: true
            activeFocusOnTab: root.available

            Accessible.role: Accessible.EditableText
            Accessible.name: root.label + " hexadecimal color"

            onEditingFinished: {
                const value = text.toLowerCase();
                if (root.available && root.validHex(value)
                        && value !== root.colorValue.toLowerCase())
                    root.colorRequested(value);
                else if (!root.validHex(value))
                    text = root.colorValue;
            }
        }
    }

    Rectangle {
        id: resetButton
        anchors.right: parent.right
        anchors.rightMargin: Theme.spaceSm
        anchors.verticalCenter: parent.verticalCenter
        width: 28
        height: 28
        radius: Theme.styledRadius(9, Theme.radiusSmall)
        visible: root.overridden
        color: resetHover.hovered ? Theme.surfaceHover : "transparent"
        border.width: activeFocus ? 2 : 1
        border.color: activeFocus ? Theme.accentBorder : Theme.border
        activeFocusOnTab: visible && root.available

        Accessible.role: Accessible.Button
        Accessible.name: "Restore " + root.label.toLowerCase()
        Accessible.description: root.baseColor.length > 0
            ? "Restore " + root.baseColor : "Remove this override"
        Accessible.onPressAction: if (root.available) root.resetRequested()

        Text {
            anchors.centerIn: parent
            text: "↺"
            color: Theme.textMuted
            font.family: Theme.monoFamily
            font.weight: Theme.bodyWeight
            font.pixelSize: Theme.fontSize(13)
        }

        HoverHandler { id: resetHover }
        TapHandler { enabled: root.available; onTapped: root.resetRequested() }
        Keys.onPressed: function(event) {
            if (root.available && (event.key === Qt.Key_Return || event.key === Qt.Key_Enter
                    || event.key === Qt.Key_Space)) {
                root.resetRequested();
                event.accepted = true;
            }
        }
        ToolTip.visible: resetHover.hovered
        ToolTip.delay: 450
        ToolTip.text: root.baseColor.length > 0
            ? "Restore " + root.baseColor : "Remove this override"
    }

    ColorDialog {
        id: colorDialog
        title: "Choose " + root.label.toLowerCase()
        onAccepted: {
            const value = root.normalizedDialogColor(selectedColor);
            if (root.validHex(value) && value !== root.colorValue.toLowerCase())
                root.colorRequested(value);
        }
    }

    onColorValueChanged: {
        if (!hexInput.activeFocus)
            hexInput.text = root.colorValue;
    }
}
