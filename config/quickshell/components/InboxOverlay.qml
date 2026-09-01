pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../theme"

PanelWindow {
    id: root

    required property var targetScreen
    required property var controller
    property string captureKind: "auto"
    property int selectedIndex: 0
    property string copyPayload: ""
    readonly property var visibleCaptures: controller.captures.slice(0, 4)

    function open() {
        root.captureKind = "auto";
        root.selectedIndex = 0;
        clearAction.reset();
        root.controller.error = "";
        root.controller.message = "";
        captureInput.text = "";
        root.visible = true;
        root.controller.refresh();
        captureInput.forceActiveFocus();
    }

    function close() {
        captureInput.text = "";
        clearAction.reset();
        root.visible = false;
    }

    function submit() {
        if (captureInput.text.trim().length > 0)
            root.controller.save(captureInput.text, root.captureKind);
    }

    function copyCapture(capture) {
        if (copyProcess.running || capture === null)
            return;
        root.copyPayload = String(capture.content || "");
        copyProcess.exec(["wl-copy"]);
    }

    screen: targetScreen
    anchors { top: true; bottom: true; left: true; right: true }
    exclusiveZone: 0
    color: "#720d0b0c"
    visible: false
    WlrLayershell.namespace: Theme.monochromeBar ? "cozy-inbox-flat" : "cozy-inbox"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    Shortcut { sequence: "Escape"; onActivated: root.close() }
    TapHandler { onTapped: root.close() }

    Connections {
        target: root.controller
        function onSaved() { root.close(); }
    }

    Process {
        id: copyProcess
        stdinEnabled: true
        onStarted: {
            write(root.copyPayload);
            root.copyPayload = "";
        }
        onExited: function(exitCode) {
            root.controller.message = exitCode === 0 ? "Capture copied." : "Could not copy that capture.";
        }
    }

    OverlaySurface {
        shown: root.visible
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.round(parent.height * 0.14)
        width: 650
        height: 360 + root.visibleCaptures.length * 42
        Column {
            anchors.fill: parent
            anchors.margins: Theme.spaceXl
            spacing: Theme.spaceMd

            Item {
                width: parent.width
                height: 42
                Column {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2
                    Text { text: "Universal Inbox"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSize(18); font.weight: Theme.strongWeight }
                    Text { text: "Catch it now. Decide what it becomes later."; color: Theme.textMuted; font.family: Theme.fontFamily; font.weight: Theme.bodyWeight; font.pixelSize: Theme.fontSize(10) }
                }
                Text {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Esc"
                    color: Theme.textMuted
                    font.family: Theme.monoFamily
                    font.weight: Theme.bodyWeight
                    font.pixelSize: Theme.fontSize(9)
                    TapHandler { onTapped: root.close() }
                }
            }

            Row {
                width: parent.width
                spacing: Theme.spaceXs
                Repeater {
                    model: [
                        { value: "auto", label: "automatic" },
                        { value: "note", label: "note" },
                        { value: "link", label: "link" },
                        { value: "snippet", label: "snippet" }
                    ]
                    Rectangle {
                        required property var modelData
                        width: (parent.width - Theme.spaceXs * 3) / 4
                        height: 30
                        radius: Theme.styledRadius(10, Theme.radiusSmall)
                        color: root.captureKind === modelData.value ? Theme.accentSoft : kindHover.hovered ? Theme.surfaceHover : "transparent"
                        border.width: root.captureKind === modelData.value ? 1 : 0
                        border.color: Theme.accentBorder
                        Text { anchors.centerIn: parent; text: modelData.label; color: root.captureKind === modelData.value ? Theme.accent : Theme.textMuted; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSize(9); font.weight: Theme.strongWeight }
                        HoverHandler { id: kindHover }
                        TapHandler { onTapped: root.captureKind = modelData.value }
                    }
                }
            }

            Rectangle {
                width: parent.width
                height: 112
                radius: Theme.styledRadius(14, Theme.radiusMedium)
                color: Theme.surface
                border.width: 1
                border.color: captureInput.activeFocus ? Theme.accentBorder : Theme.border

                TextArea {
                    id: captureInput
                    anchors.fill: parent
                    anchors.margins: Theme.spaceMd
                    color: Theme.text
                    selectionColor: Theme.accent
                    selectedTextColor: Theme.background
                    placeholderText: "A thought, link, command, quote, or something to remember…"
                    placeholderTextColor: Theme.textMuted
                    font.family: Theme.fontFamily
                    font.weight: Theme.bodyWeight
                    font.pixelSize: Theme.fontSize(12)
                    wrapMode: TextEdit.Wrap
                    background: null
                    Keys.onPressed: function(event) {
                        if (event.key === Qt.Key_Escape) {
                            root.close();
                            event.accepted = true;
                        } else if ((event.modifiers & Qt.ControlModifier)
                                && (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)) {
                            root.submit();
                            event.accepted = true;
                        }
                    }
                }
            }

            Row {
                width: parent.width
                spacing: Theme.spaceSm
                FeedbackText {
                    width: parent.width - saveButton.width - Theme.spaceSm
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.controller.error.length > 0 ? root.controller.error
                        : root.controller.message.length > 0 ? root.controller.message
                        : "Ctrl+Enter saves · Enter adds a new line"
                    tone: root.controller.error.length > 0 ? "error"
                        : root.controller.message.length > 0 ? "success" : "neutral"
                    elide: Text.ElideRight
                }
                Rectangle {
                    id: saveButton
                    width: 92
                    height: 34
                    radius: Theme.styledRadius(11, Theme.radiusSmall)
                    color: captureInput.text.trim().length > 0 && !root.controller.busy ? Theme.accent : Theme.surfaceHover
                    opacity: captureInput.text.trim().length > 0 && !root.controller.busy ? 1 : 0.55
                    Text { anchors.centerIn: parent; text: root.controller.busy ? "saving…" : "capture"; color: captureInput.text.trim().length > 0 && !root.controller.busy ? Theme.background : Theme.textMuted; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSize(10); font.weight: Theme.strongWeight }
                    TapHandler { enabled: captureInput.text.trim().length > 0 && !root.controller.busy; onTapped: root.submit() }
                }
            }

            Item {
                width: parent.width
                height: 24
                Text { anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter; text: "Recent captures · " + root.controller.total; color: Theme.textMuted; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSize(9); font.weight: Theme.strongWeight }
                ConfirmationAction {
                    id: clearAction
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    label: "clear"
                    confirmationLabel: "click again to clear"
                    visible: root.controller.total > 0
                    hoverColor: "transparent"
                    armedColor: "transparent"
                    onConfirmed: root.controller.clear()
                }
            }

            Column {
                width: parent.width
                spacing: Theme.spaceXs
                Repeater {
                    model: root.visibleCaptures
                    Rectangle {
                        id: captureRow
                        required property var modelData
                        width: parent.width
                        height: 40
                        radius: Theme.styledRadius(10, Theme.radiusSmall)
                        color: captureHover.hovered ? Theme.surfaceHover : "transparent"
                        Text { anchors.left: parent.left; anchors.leftMargin: Theme.spaceSm; anchors.verticalCenter: parent.verticalCenter; width: 54; text: String(captureRow.modelData.kind || "note"); color: Theme.accent; font.family: Theme.monoFamily; font.weight: Theme.bodyWeight; font.pixelSize: Theme.fontSize(8) }
                        Text { anchors.left: parent.left; anchors.leftMargin: 68; anchors.right: deleteText.left; anchors.rightMargin: Theme.spaceSm; anchors.verticalCenter: parent.verticalCenter; text: String(captureRow.modelData.content || "").replace(/\s+/g, " "); elide: Text.ElideRight; color: Theme.text; font.family: Theme.fontFamily; font.weight: Theme.bodyWeight; font.pixelSize: Theme.fontSize(10) }
                        Text {
                            id: deleteText
                            anchors.right: parent.right
                            anchors.rightMargin: Theme.spaceSm
                            anchors.verticalCenter: parent.verticalCenter
                            text: "×"
                            color: deleteHover.hovered ? Theme.danger : Theme.textMuted
                            font.family: Theme.monoFamily
                            font.weight: Theme.bodyWeight
                            font.pixelSize: Theme.fontSize(13)
                            HoverHandler { id: deleteHover }
                            TapHandler { onTapped: root.controller.remove(captureRow.modelData.id) }
                        }
                        HoverHandler { id: captureHover }
                        TapHandler { onTapped: root.copyCapture(captureRow.modelData) }
                    }
                }
                EmptyState { width: parent.width; visible: root.controller.total === 0; text: "Nothing captured yet"; topPadding: Theme.spaceMd }
            }
        }
    }
}
