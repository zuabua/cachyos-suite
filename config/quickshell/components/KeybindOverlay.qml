pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import "../theme"

PanelWindow {
    id: root

    required property var targetScreen
    property string query: ""
    property string selectedCategory: "All"
    property int selectedIndex: 0
    property var bindings: []
    property string error: ""
    readonly property var categories: availableCategories()
    readonly property var filteredBindings: filterBindings()

    function modifierNames(mask) {
        const names = [];
        if (mask & 64) names.push("Super");
        if (mask & 4) names.push("Ctrl");
        if (mask & 8) names.push("Alt");
        if (mask & 1) names.push("Shift");
        if (mask & 16) names.push("Mod2");
        if (mask & 32) names.push("Mod3");
        if (mask & 128) names.push("Mod5");
        return names;
    }

    function friendlyKey(key) {
        const normalized = String(key || "");
        const aliases = {
            "left": "←", "right": "→", "up": "↑", "down": "↓",
            "slash": "/", "escape": "Esc", "return": "Enter",
            "mouse:272": "Mouse 1", "mouse:273": "Mouse 2",
            "XF86AudioRaiseVolume": "Volume +", "XF86AudioLowerVolume": "Volume −",
            "XF86AudioMute": "Mute", "XF86AudioMicMute": "Mic mute",
            "XF86AudioPlay": "Media play", "XF86AudioPause": "Media pause",
            "XF86AudioNext": "Media next", "XF86AudioPrev": "Media previous",
            "XF86MonBrightnessUp": "Brightness +", "XF86MonBrightnessDown": "Brightness −",
            "PRINT": "Print"
        };
        return aliases[normalized] || aliases[normalized.toLowerCase()] || normalized.toUpperCase();
    }

    function categoryFor(description, key) {
        const value = (description + " " + key).toLowerCase();
        if (value.includes("workspace")) return "Workspaces";
        if (value.includes("screenshot") || value.includes("capture") || value.includes("screen color")) return "Capture";
        if (value.includes("volume") || value.includes("media") || value.includes("microphone") || value.includes("brightness")) return "Media";
        if (value.includes("focus") || value.includes("swap") || value.includes("window") || value.includes("fullscreen") || value.includes("floating")) return "Windows";
        if (value.includes("lock") || value.includes("mode") || value.includes("session")) return "System";
        return "Desktop";
    }

    function parseBindings(output) {
        try {
            const parsed = JSON.parse(output || "[]");
            root.bindings = parsed.filter(function(binding) {
                return binding.has_description && String(binding.description || "").trim().length > 0;
            }).map(function(binding) {
                const parts = root.modifierNames(Number(binding.modmask || 0));
                parts.push(root.friendlyKey(binding.key));
                return {
                    "description": String(binding.description).trim(),
                    "keys": parts,
                    "chord": parts.join(" + "),
                    "category": root.categoryFor(String(binding.description), String(binding.key))
                };
            }).sort(function(left, right) {
                const categoryOrder = left.category.localeCompare(right.category);
                return categoryOrder !== 0 ? categoryOrder : left.description.localeCompare(right.description);
            });
            root.selectedIndex = 0;
            root.error = "";
        } catch (exception) {
            root.bindings = [];
            root.error = "Could not read Hyprland keybinds.";
        }
    }

    function availableCategories() {
        const found = ["All"];
        ["Windows", "Workspaces", "Desktop", "Capture", "Media", "System"].forEach(function(category) {
            if (root.bindings.some(function(binding) { return binding.category === category; }))
                found.push(category);
        });
        return found;
    }

    function filterBindings() {
        const needle = root.query.trim().toLowerCase();
        return root.bindings.filter(function(binding) {
            const categoryMatches = root.selectedCategory === "All" || binding.category === root.selectedCategory;
            const textMatches = needle.length === 0
                || (binding.description + " " + binding.chord + " " + binding.category).toLowerCase().includes(needle);
            return categoryMatches && textMatches;
        });
    }

    function refresh() {
        if (!bindProcess.running)
            bindProcess.execute(["hypr", "binds"]);
    }

    function open() {
        root.query = "";
        root.selectedCategory = "All";
        root.selectedIndex = 0;
        root.error = "";
        root.visible = true;
        root.refresh();
        searchInput.forceActiveFocus();
    }

    function close() {
        root.visible = false;
    }

    screen: targetScreen
    anchors { top: true; bottom: true; left: true; right: true }
    exclusiveZone: 0
    color: "#720d0b0c"
    visible: false
    WlrLayershell.namespace: Theme.monochromeBar ? "cozy-keybinds-flat" : "cozy-keybinds"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    Shortcut { sequence: "Escape"; onActivated: root.close() }
    TapHandler { onTapped: root.close() }

    HelperCommand {
        id: bindProcess
        helper: "cozy-ipc"
        emptyJson: "[]"
        failureMessage: "Hyprland did not return its registered keybinds."
        parseFailureMessage: "Could not read Hyprland keybinds."
        onSucceeded: function(value, output) { root.parseBindings(output); }
        onFailed: function(message) {
            root.bindings = [];
            root.error = message;
        }
    }

    OverlaySurface {
        shown: root.visible
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.round(parent.height * 0.11)
        width: Math.min(760, parent.width - 48)
        height: Math.min(680, parent.height - 96)
        Column {
            anchors.fill: parent
            anchors.margins: Theme.spaceXl
            spacing: Theme.spaceMd

            Row {
                width: parent.width
                spacing: Theme.spaceMd

                Text {
                    text: "Keybinds"
                    color: Theme.text
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize(22)
                    font.weight: Theme.strongWeight
                    anchors.verticalCenter: parent.verticalCenter
                }

                Text {
                    text: root.bindings.length + " registered"
                    color: Theme.textMuted
                    font.family: Theme.monoFamily
                    font.weight: Theme.bodyWeight
                    font.pixelSize: Theme.fontSize(10)
                    anchors.verticalCenter: parent.verticalCenter
                }
            }

            Rectangle {
                width: parent.width
                height: 52
                radius: Theme.styledRadius(17, Theme.radiusMedium)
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
                    font.pixelSize: Theme.fontSize(15)
                    onTextChanged: {
                        root.query = text;
                        root.selectedIndex = 0;
                    }
                    Keys.onPressed: function(event) {
                        if (event.key === Qt.Key_Escape) {
                            root.close();
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Down) {
                            root.selectedIndex = Math.min(root.filteredBindings.length - 1, root.selectedIndex + 1);
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Up) {
                            root.selectedIndex = Math.max(0, root.selectedIndex - 1);
                            event.accepted = true;
                        }
                    }
                }

                Text {
                    anchors.left: searchInput.left
                    anchors.verticalCenter: parent.verticalCenter
                    visible: searchInput.text.length === 0
                    text: "Search an action or key…"
                    color: Theme.textMuted
                    opacity: 0.62
                    font.family: Theme.fontFamily
                    font.weight: Theme.bodyWeight
                    font.pixelSize: Theme.fontSize(15)
                }
            }

            Row {
                width: parent.width
                spacing: Theme.spaceXs

                Repeater {
                    model: root.categories

                    Rectangle {
                        required property string modelData
                        width: categoryText.implicitWidth + Theme.spaceLg
                        height: 27
                        radius: Theme.styledRadius(13, Theme.radiusSmall)
                        color: root.selectedCategory === modelData ? Theme.accentSoft
                            : categoryHover.hovered ? Theme.surfaceHover : "transparent"
                        border.width: 1
                        border.color: root.selectedCategory === modelData ? Theme.accentBorder : Theme.border

                        Text {
                            id: categoryText
                            anchors.centerIn: parent
                            text: modelData
                            color: root.selectedCategory === modelData ? Theme.accent : Theme.textMuted
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize(10)
                            font.weight: Theme.strongWeight
                        }

                        HoverHandler { id: categoryHover }
                        TapHandler {
                            onTapped: {
                                root.selectedCategory = modelData;
                                root.selectedIndex = 0;
                                searchInput.forceActiveFocus();
                            }
                        }
                    }
                }
            }

            ScrollableList {
                id: bindingList
                width: parent.width
                height: parent.height - 22 - 52 - 27 - 66 - Theme.spaceMd * 4
                model: root.filteredBindings
                currentIndex: root.selectedIndex
                onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)
                delegate: Rectangle {
                    required property int index
                    required property var modelData
                    width: bindingList.width
                    height: 52
                    radius: Theme.styledRadius(14, Theme.radiusMedium)
                    color: index === root.selectedIndex ? Theme.surfaceHover : "transparent"
                    border.width: 1
                    border.color: index === root.selectedIndex ? Theme.accentBorder : "transparent"

                    Column {
                        anchors.left: parent.left
                        anchors.leftMargin: Theme.spaceMd
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 2

                        Text {
                            text: modelData.description
                            color: Theme.text
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize(13)
                            font.weight: Theme.mediumWeight
                        }
                        Text {
                            text: modelData.category
                            color: Theme.textMuted
                            font.family: Theme.monoFamily
                            font.weight: Theme.bodyWeight
                            font.pixelSize: Theme.fontSize(9)
                        }
                    }

                    Rectangle {
                        anchors.right: parent.right
                        anchors.rightMargin: Theme.spaceMd
                        anchors.verticalCenter: parent.verticalCenter
                        width: chordText.implicitWidth + Theme.spaceLg
                        height: 28
                        radius: Theme.styledRadius(9, Theme.radiusSmall)
                        color: Theme.surface
                        border.width: 1
                        border.color: Theme.border

                        Text {
                            id: chordText
                            anchors.centerIn: parent
                            text: modelData.chord
                            color: Theme.sage
                            font.family: Theme.monoFamily
                            font.pixelSize: Theme.fontSize(10)
                            font.weight: Theme.strongWeight
                        }
                    }

                    HoverHandler { id: rowHover }
                    TapHandler { onTapped: root.selectedIndex = index }
                }

                Text {
                    anchors.centerIn: parent
                    visible: root.filteredBindings.length === 0
                    text: root.error.length > 0 ? root.error : "No registered keybinds match"
                    color: root.error.length > 0 ? Theme.danger : Theme.textMuted
                    font.family: Theme.fontFamily
                    font.weight: Theme.bodyWeight
                    font.pixelSize: Theme.fontSize(12)
                }
            }

            Text {
                anchors.right: parent.right
                text: "↑↓ browse   type to search   esc close"
                color: Theme.textMuted
                opacity: 0.66
                font.family: Theme.monoFamily
                font.weight: Theme.bodyWeight
                font.pixelSize: Theme.fontSize(9)
            }
        }
    }
}
