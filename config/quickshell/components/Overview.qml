pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import "../theme"

// Every workspace at once, with live windows. Digits jump, typing finds a
// window, and dragging a window onto another workspace moves it there.
PanelWindow {
    id: root

    required property var wallpaperController
    property string query: ""
    property int selectedCell: 0
    property int selectedMatch: 0
    property bool shown: false

    readonly property string needle: query.trim().toLowerCase()
    readonly property var cells: {
        if (!visible)
            return [];
        const ids = [];
        const workspaces = Hyprland.workspaces.values;
        for (let i = 0; i < workspaces.length; ++i) {
            const workspace = workspaces[i];
            if (workspace.id > 0 && (workspace.active || workspace.toplevels.values.length > 0))
                ids.push(workspace.id);
        }
        // One empty desk is always on offer.
        for (let id = 1; id <= 10; ++id) {
            if (ids.indexOf(id) < 0) {
                ids.push(id);
                break;
            }
        }
        return ids.sort(function(left, right) { return left - right; });
    }
    readonly property var windows: {
        if (!visible)
            return [];
        return Hyprland.toplevels.values.filter(function(window) {
            return window.workspace !== null && window.workspace.id > 0;
        });
    }
    readonly property var matches: needle.length === 0 ? [] : windows.filter(function(window) {
        return root.haystack(window).indexOf(root.needle) >= 0;
    })

    readonly property int columns: cells.length <= 3 ? Math.max(1, cells.length)
        : cells.length === 4 ? 2 : cells.length <= 6 ? 3 : 4
    readonly property int rows: Math.max(1, Math.ceil(cells.length / columns))
    readonly property real gap: 26
    readonly property real labelHeight: 34
    readonly property real aspect: height > 0 ? width / height : 16 / 9
    readonly property real cellWidth: Math.floor(Math.min(
        (width - 160 - gap * (columns - 1)) / columns,
        ((height - 210 - gap * (rows - 1)) / rows - labelHeight) * aspect, width * 0.44))
    readonly property real cellHeight: Math.floor(cellWidth / aspect)

    function haystack(window) {
        return (String(window.title || "") + " " + appId(window)).toLowerCase();
    }

    function appId(window) {
        return window.wayland ? String(window.wayland.appId || "") : "";
    }

    function cellX(index) {
        const row = Math.floor(index / columns);
        const inRow = Math.min(columns, cells.length - row * columns);
        const rowWidth = inRow * cellWidth + (inRow - 1) * gap;
        return (board.width - rowWidth) / 2 + (index % columns) * (cellWidth + gap);
    }

    function cellY(index) {
        const total = rows * (cellHeight + labelHeight) + (rows - 1) * gap;
        return (board.height - total) / 2
            + Math.floor(index / columns) * (cellHeight + labelHeight + gap);
    }

    function cellAt(x, y) {
        for (let i = 0; i < cells.length; ++i) {
            if (x >= cellX(i) && x <= cellX(i) + cellWidth
                    && y >= cellY(i) && y <= cellY(i) + cellHeight)
                return i;
        }
        return -1;
    }

    function open() {
        const focused = Hyprland.focusedMonitor;
        for (let i = 0; i < Quickshell.screens.length; ++i) {
            if (focused !== null && Quickshell.screens[i].name === focused.name)
                root.screen = Quickshell.screens[i];
        }
        Hyprland.refreshWorkspaces();
        Hyprland.refreshToplevels();
        searchInput.text = "";
        visible = true;
        const current = Hyprland.focusedWorkspace;
        selectedCell = Math.max(0, cells.indexOf(current !== null ? current.id : 1));
        selectedMatch = 0;
        searchInput.forceActiveFocus();
        shown = true;
    }

    function close() {
        shown = false;
        visible = false;
    }

    function run(request) {
        close();
        Qt.callLater(function() { Hyprland.dispatch(request); });
    }

    function goTo(id) {
        run('hl.dsp.focus({ workspace = "' + id + '" })');
    }

    function focusWindow(window) {
        run('hl.dsp.focus({ window = "address:0x' + window.address + '" })');
    }

    function moveWindow(window, id) {
        if (window.workspace !== null && window.workspace.id === id)
            return;
        Hyprland.dispatch('hl.dsp.window.move({ workspace = "' + id
            + '", follow = false, window = "address:0x' + window.address + '" })');
        refreshSoon.restart();
    }

    function accept() {
        if (needle.length === 0)
            goTo(cells[selectedCell]);
        else if (matches.length > 0)
            focusWindow(matches[Math.min(selectedMatch, matches.length - 1)]);
    }

    function step(amount) {
        if (needle.length > 0) {
            if (matches.length > 0)
                selectedMatch = (selectedMatch + (amount > 0 ? 1 : -1) + matches.length) % matches.length;
            return;
        }
        const next = selectedCell + amount;
        if (next >= 0 && next < cells.length)
            selectedCell = next;
    }

    anchors { top: true; bottom: true; left: true; right: true }
    exclusiveZone: 0
    exclusionMode: ExclusionMode.Ignore
    color: "#c70a0b0c"
    visible: false
    WlrLayershell.namespace: "cozy-overview"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    Shortcut { sequence: "Escape"; onActivated: root.close() }
    TapHandler { onTapped: root.close() }

    Timer {
        id: refreshSoon
        interval: 120
        onTriggered: {
            Hyprland.refreshWorkspaces();
            Hyprland.refreshToplevels();
        }
    }

    IpcHandler {
        target: "overview"

        function toggle(): void {
            if (root.visible)
                root.close();
            else
                root.open();
        }
    }

    GlassSurface {
        id: searchBox
        z: 2
        anchors.horizontalCenter: parent.horizontalCenter
        y: 64
        width: 440
        height: 48
        radius: 24
        color: Theme.surfaceFrostedStrong
        TapHandler { }

        Icon {
            id: searchIcon
            anchors.left: parent.left
            anchors.leftMargin: Theme.spaceLg
            anchors.verticalCenter: parent.verticalCenter
            name: "search"
            size: 16
            color: Theme.accent
        }

        TextInput {
            id: searchInput
            anchors.left: searchIcon.right
            anchors.leftMargin: Theme.spaceMd
            anchors.right: parent.right
            anchors.rightMargin: Theme.spaceLg
            anchors.verticalCenter: parent.verticalCenter
            color: Theme.text
            selectionColor: Theme.accent
            selectedTextColor: Theme.background
            font.family: Theme.fontFamily
            font.weight: Theme.bodyWeight
            font.pixelSize: Theme.fontSize(15)
            onTextChanged: {
                root.query = text;
                root.selectedMatch = 0;
            }

            Keys.onPressed: function(event) {
                if (event.key === Qt.Key_Escape)
                    root.close();
                else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                    root.accept();
                else if (event.key === Qt.Key_Right || event.key === Qt.Key_Tab)
                    root.step(1);
                else if (event.key === Qt.Key_Left || event.key === Qt.Key_Backtab)
                    root.step(-1);
                else if (event.key === Qt.Key_Down)
                    root.step(root.columns);
                else if (event.key === Qt.Key_Up)
                    root.step(-root.columns);
                else if (text.length === 0 && event.modifiers === Qt.NoModifier
                        && event.key >= Qt.Key_0 && event.key <= Qt.Key_9)
                    root.goTo(event.key === Qt.Key_0 ? 10 : event.key - Qt.Key_0);
                else
                    return;
                event.accepted = true;
            }

            Text {
                visible: searchInput.text.length === 0
                anchors.verticalCenter: parent.verticalCenter
                text: "Find a window"
                color: Theme.textMuted
                opacity: 0.7
                font: searchInput.font
            }
        }
    }

    Item {
        id: board
        anchors.fill: parent
        anchors.topMargin: 120
        anchors.bottomMargin: 70
        // Arrive as if stepping back from the desk.
        scale: root.shown ? 1 : 1.08
        opacity: root.shown ? 1 : 0

        Behavior on scale {
            enabled: root.shown
            NumberAnimation { duration: 220; easing.type: Easing.OutExpo }
        }
        Behavior on opacity {
            enabled: root.shown
            NumberAnimation { duration: Theme.animationFast }
        }

        Repeater {
            model: root.cells

            Item {
                id: cell
                required property int index
                required property int modelData
                readonly property bool selected: root.needle.length === 0 && root.selectedCell === index
                readonly property bool dropTarget: board.dropIndex === index
                readonly property var workspace: Hyprland.workspaces.values.find(function(item) {
                    return item.id === cell.modelData;
                }) || null
                readonly property bool empty: workspace === null
                    || workspace.toplevels.values.length === 0

                x: root.cellX(index)
                y: root.cellY(index)
                width: root.cellWidth
                height: root.cellHeight + root.labelHeight

                ClippingRectangle {
                    width: root.cellWidth
                    height: root.cellHeight
                    radius: 16
                    color: Theme.background

                    Image {
                        anchors.fill: parent
                        source: {
                            const name = cell.workspace !== null && cell.workspace.monitor !== null
                                ? cell.workspace.monitor.name : root.screen ? root.screen.name : "";
                            const path = root.wallpaperController.selectionFor(name);
                            return path.length > 0 ? "file://"
                                + path.split("/").map(encodeURIComponent).join("/") : "";
                        }
                        sourceSize.width: 900
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        opacity: cell.empty ? 0.35 : 0.75
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: cell.empty
                        text: "+"
                        color: Theme.text
                        opacity: 0.7
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize(32)
                        font.weight: Theme.bodyWeight
                    }
                }

                Rectangle {
                    width: root.cellWidth
                    height: root.cellHeight
                    radius: 16
                    color: "transparent"
                    border.width: cell.selected || cell.dropTarget ? 3 : 1
                    border.color: cell.selected || cell.dropTarget ? Theme.accent
                        : cellHover.hovered ? Theme.accentBorder : Theme.border
                    Behavior on border.color { ColorAnimation { duration: Theme.animationFast } }
                }

                HoverHandler { id: cellHover }
                TapHandler { onTapped: root.goTo(cell.modelData) }

                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    height: root.labelHeight - 8
                    spacing: Theme.spaceSm

                    KeyCap {
                        anchors.verticalCenter: parent.verticalCenter
                        key: String(cell.modelData % 10)
                        bright: cell.workspace !== null && cell.workspace.focused
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: cell.empty
                        text: "Empty"
                        color: Theme.textMuted
                        font.family: Theme.fontFamily
                        font.weight: Theme.bodyWeight
                        font.pixelSize: Theme.fontSize(11)
                    }
                }
            }
        }

        property int dropIndex: -1

        Repeater {
            model: root.windows

            Item {
                id: thumb
                required property var modelData
                readonly property var ipc: modelData.lastIpcObject || ({})
                readonly property var monitor: modelData.monitor
                readonly property int cellIndex: modelData.workspace !== null
                    ? root.cells.indexOf(modelData.workspace.id) : -1
                readonly property real screenWidth: monitor ? monitor.width / monitor.scale : 1
                readonly property real screenHeight: monitor ? monitor.height / monitor.scale : 1
                readonly property bool placed: cellIndex >= 0 && monitor !== null
                    && ipc.at !== undefined && ipc.size !== undefined
                readonly property bool matched: root.needle.length === 0
                    || root.matches.indexOf(modelData) >= 0
                readonly property bool chosen: root.needle.length > 0 && root.matches.length > 0
                    && root.matches[Math.min(root.selectedMatch, root.matches.length - 1)] === modelData
                property point pointer: Qt.point(0, 0)

                visible: placed
                x: placed ? root.cellX(cellIndex) + (ipc.at[0] - monitor.x) / screenWidth * root.cellWidth
                    + (drag.active ? drag.activeTranslation.x : 0) : 0
                y: placed ? root.cellY(cellIndex) + (ipc.at[1] - monitor.y) / screenHeight * root.cellHeight
                    + (drag.active ? drag.activeTranslation.y : 0) : 0
                z: drag.active ? 10 : chosen ? 3 : ipc.floating ? 2 : 1
                width: placed ? Math.max(8, ipc.size[0] / screenWidth * root.cellWidth) : 0
                height: placed ? Math.max(8, ipc.size[1] / screenHeight * root.cellHeight) : 0
                opacity: !matched ? 0.22 : drag.active ? 0.85 : 1
                scale: drag.active ? 0.8 : 1

                Behavior on opacity { NumberAnimation { duration: Theme.animationFast } }
                Behavior on scale { NumberAnimation { duration: Theme.animationFast } }

                ClippingRectangle {
                    anchors.fill: parent
                    radius: 7
                    color: Theme.withAlpha(String(Theme.background), "e0")

                    ScreencopyView {
                        anchors.fill: parent
                        captureSource: root.visible && thumb.placed ? thumb.modelData.wayland : null
                        live: true
                    }
                }

                Rectangle {
                    anchors.fill: parent
                    radius: 7
                    color: "transparent"
                    border.width: thumb.chosen ? 3 : 1
                    border.color: thumb.chosen || thumbHover.hovered ? Theme.accent : Theme.border
                }

                IconImage {
                    readonly property var entry: DesktopEntries.heuristicLookup(root.appId(thumb.modelData))
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 8
                    implicitSize: Math.max(16, Math.min(34, thumb.height * 0.2))
                    source: Quickshell.iconPath(entry && entry.icon ? entry.icon
                        : root.appId(thumb.modelData), true)
                }

                Rectangle {
                    visible: thumbHover.hovered && !drag.active || thumb.chosen
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: parent.top
                    anchors.topMargin: 8
                    width: Math.min(parent.width - 16, windowTitle.implicitWidth + 20)
                    height: 26
                    radius: 13
                    color: Theme.surfaceFrostedStrong

                    Text {
                        id: windowTitle
                        anchors.centerIn: parent
                        width: Math.min(implicitWidth, parent.width - 16)
                        elide: Text.ElideRight
                        text: thumb.modelData.title || root.appId(thumb.modelData)
                        textFormat: Text.PlainText
                        color: Theme.text
                        font.family: Theme.fontFamily
                        font.weight: Theme.mediumWeight
                        font.pixelSize: Theme.fontSize(10)
                    }
                }

                HoverHandler { id: thumbHover }
                TapHandler { onTapped: root.focusWindow(thumb.modelData) }
                DragHandler {
                    id: drag
                    target: null
                    onCentroidChanged: {
                        if (!active)
                            return;
                        thumb.pointer = board.mapFromItem(null, centroid.scenePosition);
                        board.dropIndex = root.cellAt(thumb.pointer.x, thumb.pointer.y);
                    }
                    onActiveChanged: {
                        if (active)
                            return;
                        const target = board.dropIndex;
                        board.dropIndex = -1;
                        if (target >= 0)
                            root.moveWindow(thumb.modelData, root.cells[target]);
                    }
                }
            }
        }
    }

    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 28
        spacing: Theme.spaceXl

        KeyCap { key: "1–0"; label: "jump" }
        KeyCap { key: "A–Z"; label: "find a window" }
        KeyCap { key: "drag"; label: "move a window" }
        KeyCap { key: "↵"; label: root.needle.length > 0
            ? (root.matches.length > 0 ? "open · " + root.matches.length + " found" : "nothing found") : "open"; bright: true }
    }
}
