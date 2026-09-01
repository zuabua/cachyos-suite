pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import "../theme"

PanelWindow {
    id: root

    required property var targetScreen
    required property var controller
    property string selectedMonitorName: ""
    property var knownScreenNames: []
    property string transitionNotice: ""
    property string query: ""
    property int selectedIndex: 0
    readonly property var filteredImages: filterImages()
    onFilteredImagesChanged: root.selectedIndex = Math.max(0,
        Math.min(root.selectedIndex, root.filteredImages.length - 1))

    function screenNames() {
        const names = [];
        for (let index = 0; index < Quickshell.screens.length; ++index)
            names.push(Quickshell.screens[index].name);
        return names;
    }

    function reconcileScreens() {
        const current = root.screenNames();
        if (root.knownScreenNames.length === 0) {
            root.knownScreenNames = current;
            return;
        }
        const removed = root.knownScreenNames.filter(function(name) {
            return !current.includes(name);
        });
        const added = current.filter(function(name) {
            return !root.knownScreenNames.includes(name);
        });
        if (!current.includes(root.selectedMonitorName) && current.length > 0) {
            const previous = root.selectedMonitorName;
            root.selectedMonitorName = current[0];
            root.selectedIndex = 0;
            root.transitionNotice = previous.length > 0
                ? previous + " disconnected; editing " + current[0]
                    + ". Its saved wallpaper is kept for reconnection."
                : "Editing " + current[0] + ".";
        } else if (added.length > 0) {
            const restored = root.controller.selectionFor(added[0]).length > 0;
            root.transitionNotice = added[0] + " reconnected"
                + (restored ? "; its saved wallpaper was restored." : ".");
        } else if (removed.length > 0) {
            root.transitionNotice = removed[0]
                + " disconnected; its saved wallpaper is kept for reconnection.";
        }
        root.knownScreenNames = current;
    }

    function fileName(path) {
        const parts = path.split("/");
        return parts.length > 0 ? parts[parts.length - 1] : path;
    }

    function filterImages() {
        const needle = root.query.trim().toLowerCase();
        if (needle.length === 0)
            return root.controller.images;
        return root.controller.images.filter(function(path) {
            return root.fileName(path).toLowerCase().includes(needle);
        });
    }

    function open() {
        const current = root.screenNames();
        root.knownScreenNames = current;
        root.selectedMonitorName = current.includes(root.targetScreen.name)
            ? root.targetScreen.name : (current[0] || "");
        root.transitionNotice = "";
        root.query = "";
        root.selectedIndex = 0;
        root.controller.refreshCatalog();
        root.controller.refreshSelections();
        root.visible = true;
        searchInput.forceActiveFocus();
    }

    function close() {
        root.visible = false;
    }

    function choose(path) {
        if (root.selectedMonitorName.length === 0)
            return;
        root.controller.setSelection(root.selectedMonitorName, path);
    }

    screen: targetScreen
    anchors { top: true; bottom: true; left: true; right: true }
    exclusiveZone: 0
    color: "#720d0b0c"
    visible: false
    WlrLayershell.namespace: Theme.monochromeBar
        ? "cozy-wallpapers-flat" : "cozy-wallpapers"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    Shortcut { sequence: "Escape"; onActivated: root.close() }
    TapHandler {
        onTapped: function(eventPoint) {
            const point = eventPoint.position;
            if (point.x < drawer.x || point.y < drawer.y
                    || point.x > drawer.x + drawer.width
                    || point.y > drawer.y + drawer.height)
                root.close();
        }
    }

    Timer {
        interval: 3000
        running: root.visible
        repeat: true
        onTriggered: {
            root.reconcileScreens();
            root.controller.refreshCatalog();
            root.controller.refreshSelections();
        }
    }

    OverlaySurface {
        id: drawer
        shown: root.visible
        animated: false
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.round(parent.height * 0.1)
        width: Math.min(940, parent.width - 80)
        height: Math.min(650, parent.height - 120)
        radius: Theme.styledRadius(26, Theme.radiusLarge)
        Column {
            anchors.fill: parent
            anchors.margins: Theme.spaceXl
            spacing: Theme.spaceMd

            Item {
                width: parent.width
                height: 38

                Text {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Wallpapers"
                    color: Theme.text
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize(19)
                    font.weight: Theme.strongWeight
                }

                Row {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Theme.spaceSm

                    Rectangle {
                        width: folderLabel.implicitWidth + Theme.spaceLg * 2
                        height: 30
                        radius: Theme.styledRadius(10, Theme.radiusSmall)
                        color: folderHover.hovered ? Theme.surfaceHover : Theme.surface
                        Text {
                            id: folderLabel
                            anchors.centerIn: parent
                            text: "open folder"
                            color: Theme.textMuted
                            font.family: Theme.fontFamily
                            font.weight: Theme.bodyWeight
                            font.pixelSize: Theme.fontSize(10)
                        }
                        HoverHandler { id: folderHover }
                        TapHandler {
                            onTapped: {
                                root.controller.openDirectory();
                                root.close();
                            }
                        }
                    }

                    Rectangle {
                        width: 30
                        height: 30
                        radius: Theme.styledRadius(10, Theme.radiusSmall)
                        color: refreshHover.hovered ? Theme.surfaceHover : Theme.surface
                        Text {
                            anchors.centerIn: parent
                            text: "↻"
                            color: Theme.sage
                            font.pixelSize: Theme.fontSize(14)
                        }
                        HoverHandler { id: refreshHover }
                        TapHandler { onTapped: root.controller.refreshCatalog() }
                    }
                }
            }

            Row {
                width: parent.width
                height: 32
                spacing: Theme.spaceSm

                Repeater {
                    id: monitorRepeater
                    model: Quickshell.screens
                    onCountChanged: root.reconcileScreens()

                    Rectangle {
                        required property var modelData
                        readonly property bool active: root.selectedMonitorName === modelData.name
                        width: monitorLabel.implicitWidth + Theme.spaceLg * 2
                        height: 30
                        radius: Theme.styledRadius(10, Theme.radiusSmall)
                        color: active ? Theme.accentSoft : monitorHover.hovered ? Theme.surfaceHover : Theme.surface
                        border.width: active ? 1 : 0
                        border.color: Theme.accentBorder

                        Text {
                            id: monitorLabel
                            anchors.centerIn: parent
                            text: parent.modelData.name
                            color: parent.active ? Theme.accent : Theme.textMuted
                            font.family: Theme.monoFamily
                            font.weight: Theme.bodyWeight
                            font.pixelSize: Theme.fontSize(10)
                        }
                        HoverHandler { id: monitorHover }
                        TapHandler {
                            onTapped: {
                                root.selectedMonitorName = parent.modelData.name;
                                root.transitionNotice = "";
                                root.selectedIndex = 0;
                            }
                        }
                    }
                }

                Rectangle {
                    width: defaultLabel.implicitWidth + Theme.spaceLg * 2
                    height: 30
                    radius: Theme.styledRadius(10, Theme.radiusSmall)
                    color: defaultHover.hovered ? Theme.surfaceHover : "transparent"
                    Text {
                        id: defaultLabel
                        anchors.centerIn: parent
                        text: "use built-in"
                        color: Theme.textMuted
                        font.family: Theme.fontFamily
                        font.weight: Theme.bodyWeight
                        font.pixelSize: Theme.fontSize(10)
                    }
                    HoverHandler { id: defaultHover }
                    TapHandler {
                        onTapped: {
                            if (root.selectedMonitorName.length > 0)
                                root.controller.clearSelection(root.selectedMonitorName);
                        }
                    }
                }
            }

            Rectangle {
                width: parent.width
                height: 44
                radius: Theme.styledRadius(14, Theme.radiusMedium)
                color: Theme.surface
                border.width: 1
                border.color: searchInput.activeFocus ? Theme.accentBorder : Theme.border

                TextInput {
                    id: searchInput
                    anchors.left: parent.left
                    anchors.leftMargin: Theme.spaceLg
                    anchors.right: parent.right
                    anchors.rightMargin: Theme.spaceLg
                    anchors.verticalCenter: parent.verticalCenter
                    color: Theme.text
                    selectionColor: Theme.accent
                    selectedTextColor: Theme.background
                    font.family: Theme.fontFamily
                    font.weight: Theme.bodyWeight
                    font.pixelSize: Theme.fontSize(14)
                    onTextChanged: {
                        root.query = text;
                        root.selectedIndex = 0;
                    }
                    Keys.onPressed: function(event) {
                        const columns = Math.max(1, Math.floor(gallery.width / gallery.cellWidth));
                        if (event.key === Qt.Key_Escape) {
                            root.close();
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Right) {
                            root.selectedIndex = Math.min(root.filteredImages.length - 1, root.selectedIndex + 1);
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Left) {
                            root.selectedIndex = Math.max(0, root.selectedIndex - 1);
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Down) {
                            root.selectedIndex = Math.min(root.filteredImages.length - 1, root.selectedIndex + columns);
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Up) {
                            root.selectedIndex = Math.max(0, root.selectedIndex - columns);
                            event.accepted = true;
                        } else if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                                && root.filteredImages.length > 0) {
                            root.choose(root.filteredImages[root.selectedIndex]);
                            event.accepted = true;
                        }
                    }
                }

                Text {
                    anchors.left: searchInput.left
                    anchors.verticalCenter: parent.verticalCenter
                    visible: searchInput.text.length === 0
                    text: "Search by filename…"
                    color: Theme.textMuted
                    opacity: 0.62
                    font.family: Theme.fontFamily
                    font.weight: Theme.bodyWeight
                    font.pixelSize: Theme.fontSize(14)
                }
            }

            GridView {
                id: gallery
                width: parent.width
                height: parent.height - 38 - 32 - 44 - footer.height - Theme.spaceMd * 4
                model: root.filteredImages
                cellWidth: Math.max(180, width / Math.max(1, Math.floor(width / 210)))
                cellHeight: 144
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                currentIndex: root.selectedIndex

                ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded; width: 5 }

                delegate: Item {
                    required property int index
                    required property string modelData
                    width: gallery.cellWidth
                    height: gallery.cellHeight

                    WallpaperTile {
                        anchors.fill: parent
                        anchors.margins: Theme.spaceXs
                        imagePath: parent.modelData
                        selected: root.selectedMonitorName.length > 0
                            && root.controller.selectionFor(root.selectedMonitorName) === parent.modelData
                        onActivated: {
                            root.selectedIndex = parent.index;
                            root.choose(parent.modelData);
                        }
                    }
                }

                EmptyState {
                    anchors.centerIn: parent
                    visible: root.filteredImages.length === 0
                    text: root.controller.loading ? "Scanning wallpapers…"
                        : root.query.length > 0 ? "No matching wallpapers"
                        : "No images yet\nAdd some to " + root.controller.directory
                    font.pixelSize: Theme.fontSize(12)
                    lineHeight: 1.5
                }
            }

            FeedbackText {
                id: footer
                width: parent.width
                horizontalAlignment: Text.AlignRight
                text: root.controller.error.length > 0 ? root.controller.error
                    : root.transitionNotice.length > 0 ? root.transitionNotice
                    : root.controller.notice.length > 0 ? root.controller.notice
                    : "Choose a monitor, then select its wallpaper   ·   esc close"
                tone: root.controller.error.length > 0 ? "error" : "neutral"
                opacity: 0.72
                font.family: Theme.monoFamily
                font.weight: Theme.bodyWeight
            }
        }
    }
}
