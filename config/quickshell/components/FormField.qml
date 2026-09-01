import QtQuick
import "../theme"

Rectangle {
    id: root

    property alias text: input.text
    property alias echoMode: input.echoMode
    property alias inputMethodHints: input.inputMethodHints
    property alias validator: input.validator
    property string label: ""
    property string placeholder: ""
    property string fontFamily: Theme.fontFamily
    property int fontPixelSize: Theme.fontSize(11)
    property bool hidePlaceholderOnFocus: true
    readonly property bool focused: input.activeFocus
    signal accepted()

    function focusInput() {
        input.forceActiveFocus();
    }

    implicitHeight: label.length > 0 ? 48 : 36
    radius: Theme.styledRadius(11, Theme.radiusSmall)
    color: Theme.surface
    border.width: 1
    border.color: input.activeFocus ? Theme.accentBorder : Theme.border

    Text {
        anchors.left: parent.left
        anchors.leftMargin: Theme.spaceMd
        anchors.top: parent.top
        anchors.topMargin: 6
        visible: root.label.length > 0
        text: root.label
        color: Theme.textMuted
        font.family: Theme.fontFamily
        font.weight: Theme.bodyWeight
        font.pixelSize: Theme.fontSize(8)
    }

    TextInput {
        id: input
        x: Theme.spaceMd
        y: root.label.length > 0 ? 19 : 0
        width: parent.width - Theme.spaceMd * 2
        height: parent.height - y
        verticalAlignment: TextInput.AlignVCenter
        color: Theme.text
        selectionColor: Theme.accent
        selectedTextColor: Theme.background
        font.family: root.fontFamily
        font.weight: Theme.bodyWeight
        font.pixelSize: root.fontPixelSize
        clip: true
        activeFocusOnTab: true

        Accessible.role: Accessible.EditableText
        Accessible.name: root.label.length > 0 ? root.label : root.placeholder
        Accessible.passwordEdit: echoMode === TextInput.Password

        Text {
            anchors.fill: parent
            verticalAlignment: Text.AlignVCenter
            visible: input.text.length === 0
                && (!root.hidePlaceholderOnFocus || !input.activeFocus)
            text: root.placeholder
            color: Theme.textMuted
            opacity: root.label.length > 0 ? 1 : 0.62
            font: input.font
            elide: Text.ElideRight
        }

        Keys.onPressed: function(event) {
            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                root.accepted();
                event.accepted = true;
            }
        }
    }
}
