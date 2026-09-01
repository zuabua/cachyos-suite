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
    required property var privacyController
    property string query: ""
    property int selectedIndex: 0
    property var entries: []
    property string error: ""
    property string imagePreviewSource: ""
    property string imagePreviewError: ""
    property bool imagePreviewLoading: false
    property bool previewPending: false
    readonly property string helperPath: privacyController.helperPath
    readonly property var filteredEntries: filterEntries()
    readonly property var selectedEntry: selectedIndex >= 0
        && selectedIndex < filteredEntries.length ? filteredEntries[selectedIndex] : null

    function parseEntries(output) {
        root.entries = output.split("\n").filter(function(line) {
            return line.length > 0 && line.indexOf("\t") > 0;
        }).map(function(line) {
            const separator = line.indexOf("\t");
            const preview = line.slice(separator + 1).replace(/\s+/g, " ").trim();
            const image = preview.startsWith("[[ binary data");
            const dimensions = preview.match(/(\d+)\s*x\s*(\d+)/i);
            const format = preview.match(/\b(png|jpe?g|webp|gif|bmp|tiff?)\b/i);
            const imageDetail = image ? [
                format ? format[1].toUpperCase() : "Image",
                dimensions ? dimensions[1] + "×" + dimensions[2] : ""
            ].filter(function(value) { return value.length > 0; }).join(" · ") : "";
            return {
                "id": line.slice(0, separator),
                "preview": preview,
                "image": image,
                "imageDetail": imageDetail
            };
        });
        root.selectedIndex = Math.min(root.selectedIndex, Math.max(0, root.filteredEntries.length - 1));
        root.requestImagePreview();
    }

    function filterEntries() {
        const needle = root.query.trim().toLowerCase();
        if (needle.length === 0)
            return root.entries;
        return root.entries.filter(function(entry) {
            return entry.preview.toLowerCase().includes(needle);
        });
    }

    function refresh() {
        if (!listProcess.running)
            listProcess.exec([root.helperPath, "list"]);
    }

    function open() {
        root.query = "";
        root.selectedIndex = 0;
        clearAction.reset();
        root.error = "";
        root.visible = true;
        root.refresh();
        searchInput.forceActiveFocus();
    }

    function close() {
        root.visible = false;
        clearAction.reset();
        root.imagePreviewSource = "";
        if (!previewClearProcess.running)
            previewClearProcess.exec([root.helperPath, "preview-clear"]);
    }

    function copyEntry(entry) {
        if (!entry || actionProcess.running)
            return;
        actionProcess.exec([root.helperPath, "copy", entry.id]);
        root.close();
    }

    function deleteEntry(entry) {
        if (!entry || actionProcess.running)
            return;
        actionProcess.exec([root.helperPath, "delete", entry.id]);
    }

    function requestClear() {
        clearAction.request();
    }

    function requestImagePreview() {
        root.imagePreviewError = "";
        if (root.selectedEntry === null || !root.selectedEntry.image) {
            root.imagePreviewSource = "";
            root.imagePreviewLoading = false;
            previewTimer.stop();
            return;
        }
        root.imagePreviewLoading = true;
        previewTimer.restart();
    }

    onSelectedIndexChanged: root.requestImagePreview()
    onQueryChanged: Qt.callLater(root.requestImagePreview)

    screen: targetScreen
    anchors { top: true; bottom: true; left: true; right: true }
    exclusiveZone: 0
    color: "#720d0b0c"
    visible: false
    WlrLayershell.namespace: Theme.monochromeBar
        ? "cozy-clipboard-flat" : "cozy-clipboard"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    Shortcut { sequence: "Escape"; onActivated: root.close() }

    TapHandler { onTapped: root.close() }

    Process {
        id: listProcess
        stdout: StdioCollector {
            onStreamFinished: root.parseEntries(text)
        }
        onExited: function(exitCode) {
            if (exitCode !== 0)
                root.error = "Could not read clipboard history.";
        }
    }

    Process {
        id: actionProcess
        onExited: function(exitCode) {
            if (exitCode !== 0)
                root.error = "The clipboard action failed.";
            if (root.visible)
                root.refresh();
        }
    }

    Process {
        id: previewProcess
        stdout: StdioCollector {
            onStreamFinished: {
                const path = text.trim();
                if (path.length > 0)
                    root.imagePreviewSource = "file://" + path;
            }
        }
        stderr: StdioCollector {
            onStreamFinished: {
                if (text.trim().length > 0)
                    root.imagePreviewError = text.trim().replace(/^cozy-clipboard:\s*/, "");
            }
        }
        onExited: function(exitCode) {
            root.imagePreviewLoading = false;
            if (exitCode !== 0 && root.imagePreviewError.length === 0)
                root.imagePreviewError = "Preview unavailable";
            if (root.previewPending) {
                root.previewPending = false;
                previewTimer.restart();
            }
        }
    }

    Process { id: previewClearProcess }

    Timer {
        id: previewTimer
        interval: 90
        onTriggered: {
            if (previewProcess.running) {
                root.previewPending = true;
                return;
            }
            if (root.selectedEntry !== null && root.selectedEntry.image)
                previewProcess.exec([root.helperPath, "preview", root.selectedEntry.id]);
        }
    }

    OverlaySurface {
        id: drawer
        shown: root.visible
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.round(parent.height * 0.16)
        width: 720
        height: 520
        Column {
            anchors.fill: parent
            anchors.margins: Theme.spaceXl
            spacing: Theme.spaceMd

            Rectangle {
                width: parent.width
                height: 54
                radius: Theme.styledRadius(18, Theme.radiusMedium)
                color: Theme.surface
                border.width: 1
                border.color: searchInput.activeFocus ? Theme.accentBorder : Theme.border

                Text {
                    id: searchMark
                    anchors.left: parent.left
                    anchors.leftMargin: Theme.spaceLg
                    anchors.verticalCenter: parent.verticalCenter
                    text: "⌕"
                    color: Theme.sage
                    font.family: Theme.monoFamily
                    font.weight: Theme.bodyWeight
                    font.pixelSize: Theme.fontSize(18)
                }

                TextInput {
                    id: searchInput
                    anchors.left: searchMark.right
                    anchors.leftMargin: Theme.spaceMd
                    anchors.right: parent.right
                    anchors.rightMargin: Theme.spaceLg
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.query
                    color: Theme.text
                    selectionColor: Theme.accent
                    selectedTextColor: Theme.background
                    font.family: Theme.fontFamily
                    font.weight: Theme.bodyWeight
                    font.pixelSize: Theme.fontSize(16)
                    onTextChanged: {
                        root.query = text;
                        root.selectedIndex = 0;
                    }

                    Keys.onPressed: function(event) {
                        if (event.key === Qt.Key_Escape) {
                            root.close();
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Down) {
                            root.selectedIndex = Math.min(root.filteredEntries.length - 1, root.selectedIndex + 1);
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Up) {
                            root.selectedIndex = Math.max(0, root.selectedIndex - 1);
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Delete
                                && (event.modifiers & Qt.ControlModifier)) {
                            root.requestClear();
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Delete && root.filteredEntries.length > 0) {
                            root.deleteEntry(root.filteredEntries[root.selectedIndex]);
                            event.accepted = true;
                        } else if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                                && root.filteredEntries.length > 0) {
                            root.copyEntry(root.filteredEntries[root.selectedIndex]);
                            event.accepted = true;
                        }
                    }
                }

                Text {
                    anchors.left: searchInput.left
                    anchors.verticalCenter: parent.verticalCenter
                    visible: searchInput.text.length === 0
                    text: "Search clipboard history…"
                    color: Theme.textMuted
                    opacity: 0.62
                    font.family: Theme.fontFamily
                    font.weight: Theme.bodyWeight
                    font.pixelSize: Theme.fontSize(16)
                }
            }

            Item {
                width: parent.width
                height: 24

                Text {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.filteredEntries.length + (root.filteredEntries.length === 1 ? " item" : " items")
                    color: Theme.textMuted
                    font.family: Theme.monoFamily
                    font.weight: Theme.bodyWeight
                    font.pixelSize: Theme.fontSize(10)
                }

                ConfirmationAction {
                    id: clearAction
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    label: "clear all"
                    confirmationLabel: "press again to clear"
                    available: root.entries.length > 0
                    height: 24
                    onConfirmed: actionProcess.exec([root.helperPath, "clear"])
                }
            }

            Row {
                id: contentRow
                width: parent.width
                height: parent.height - 54 - 24 - Theme.spaceMd * 3 - footer.height
                spacing: Theme.spaceMd

                ScrollableList {
                    id: clipboardList
                    width: root.selectedEntry !== null && root.selectedEntry.image
                        ? 388 : contentRow.width
                    height: parent.height
                    model: root.filteredEntries
                    currentIndex: root.selectedIndex

                    Behavior on width {
                        NumberAnimation { duration: Theme.animationNormal; easing.type: Easing.OutCubic }
                    }

                    delegate: ClipboardRow {
                        required property int index
                        required property var modelData
                        width: clipboardList.width
                        entry: modelData
                        selected: index === root.selectedIndex
                        onActivated: root.copyEntry(modelData)
                        onDeleteRequested: root.deleteEntry(modelData)
                    }

                    EmptyState {
                        anchors.centerIn: parent
                        visible: root.filteredEntries.length === 0
                        text: root.query.length > 0 ? "No matching clipboard entries" : "Clipboard history is empty"
                        font.pixelSize: Theme.fontSize(12)
                    }
                }

                Rectangle {
                    visible: root.selectedEntry !== null && root.selectedEntry.image
                    width: visible ? contentRow.width - clipboardList.width - contentRow.spacing : 0
                    height: parent.height
                    radius: Theme.radiusMedium
                    color: Theme.surface
                    border.width: 1
                    border.color: Theme.border
                    clip: true

                    Column {
                        anchors.fill: parent
                        anchors.margins: Theme.spaceMd
                        spacing: Theme.spaceSm

                        Item {
                            width: parent.width
                            height: 28

                            Text {
                                anchors.left: parent.left
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Image preview"
                                color: Theme.text
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSize(11)
                                font.weight: Theme.strongWeight
                            }
                            Text {
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                text: root.selectedEntry !== null ? root.selectedEntry.imageDetail : ""
                                color: Theme.textMuted
                                font.family: Theme.monoFamily
                                font.weight: Theme.bodyWeight
                                font.pixelSize: Theme.fontSize(8)
                            }
                        }

                        Rectangle {
                            width: parent.width
                            height: parent.height - 28 - Theme.spaceSm
                            radius: Theme.styledRadius(12, Theme.radiusSmall)
                            color: Theme.withAlpha(Theme.background, "70")

                            Image {
                                anchors.fill: parent
                                anchors.margins: Theme.spaceSm
                                source: root.imagePreviewSource
                                fillMode: Image.PreserveAspectFit
                                asynchronous: true
                                cache: false
                                visible: status === Image.Ready
                                onStatusChanged: {
                                    if (status === Image.Error && source.toString().length > 0)
                                        root.imagePreviewError = "This image could not be displayed";
                                }
                            }

                            Text {
                                anchors.centerIn: parent
                                width: parent.width - Theme.spaceLg * 2
                                horizontalAlignment: Text.AlignHCenter
                                wrapMode: Text.Wrap
                                visible: root.imagePreviewLoading || root.imagePreviewError.length > 0
                                text: root.imagePreviewError.length > 0
                                    ? root.imagePreviewError : "Loading preview…"
                                color: root.imagePreviewError.length > 0 ? Theme.warning : Theme.textMuted
                                font.family: Theme.fontFamily
                                font.weight: Theme.bodyWeight
                                font.pixelSize: Theme.fontSize(10)
                            }
                        }
                    }
                }
            }

            Text {
                id: footer
                width: parent.width
                horizontalAlignment: Text.AlignRight
                text: root.error.length > 0 ? root.error
                    : (root.privacyController.privacyEnabled ? "privacy exclusions on   ·   " : "privacy exclusions off   ·   ")
                        + "↑↓ move   ↵ copy   del remove   ctrl+del clear   esc close"
                color: root.error.length > 0 ? Theme.danger : Theme.textMuted
                opacity: 0.72
                font.family: Theme.monoFamily
                font.weight: Theme.bodyWeight
                font.pixelSize: Theme.fontSize(9)
            }
        }
    }
}
