import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import "../theme"

PanelWindow {
    id: root

    required property var targetScreen
    required property var controller
    required property var timers
    property string query: ""
    property int selectedIndex: 0
    property string activeMode: "all"
    property var pendingResult: null
    property bool launchBusy: false
    property string launchError: ""
    property string confirmDeleteId: ""
    property string processError: ""
    property bool launchDismissed: false
    readonly property int resultLimit: 7
    readonly property var modes: ["all", "windows", "apps", "scenes", "settings", "files", "actions"]
    readonly property var settingsEntries: [
        { "page": "overview", "title": "Cozy Settings", "detail": "Desktop overview", "keywords": "home control panel" },
        { "page": "appearance", "title": "Appearance Settings", "detail": "Themes, wallpaper and atmosphere", "keywords": "color blur palette" },
        { "page": "audio", "title": "Audio Settings", "detail": "Output, microphone and volume", "keywords": "sound speaker mute" },
        { "page": "connectivity", "title": "Connectivity Settings", "detail": "Wi-Fi and Bluetooth", "keywords": "network wireless devices" },
        { "page": "input", "title": "Input Settings", "detail": "Keyboard layout, pointer and touchpad", "keywords": "mouse sensitivity natural scroll" },
        { "page": "keyboard", "title": "Keyboard Shortcuts", "detail": "Registered keys and actions", "keywords": "bindings hotkeys" },
        { "page": "displays", "title": "Display Settings", "detail": "Monitor layout and scaling", "keywords": "screen primary secondary scale" },
        { "page": "applications", "title": "Application Settings", "detail": "Default workspace placement", "keywords": "windows rules workspace" },
        { "page": "power", "title": "Power Settings", "detail": "Idle, lock and suspend", "keywords": "battery sleep" },
        { "page": "notifications", "title": "Notification Settings", "detail": "Quiet mode and history", "keywords": "alerts" },
        { "page": "gaming", "title": "Gaming Settings", "detail": "Gaming mode and readiness", "keywords": "performance games" },
        { "page": "backup", "title": "Backup Settings", "detail": "Encrypted Backblaze protection", "keywords": "cloud restic b2 restore recovery files folders snapshots" },
        { "page": "system", "title": "System Settings", "detail": "Hardware and diagnostics", "keywords": "doctor gpu version" }
    ]
    readonly property var actionEntries: [
        { "id": "lock", "title": "Lock Screen", "detail": "Secure this session", "keywords": "sleep security", "icon": "system-lock-screen-symbolic", "command": ["loginctl", "lock-session"] },
        { "id": "wallpaper", "title": "Choose Wallpaper", "detail": "Open the wallpaper library", "keywords": "background image", "icon": "preferences-desktop-wallpaper-symbolic", "command": ["qs", "ipc", "call", "wallpaper", "toggle"] },
        { "id": "clipboard", "title": "Open Clipboard", "detail": "Search clipboard history", "keywords": "copy paste", "icon": "edit-paste-symbolic", "command": ["qs", "ipc", "call", "clipboard", "toggle"] },
        { "id": "keybinds", "title": "Show Keyboard Shortcuts", "detail": "Open the keybind drawer", "keywords": "keys bindings help", "icon": "input-keyboard-symbolic", "command": ["qs", "ipc", "call", "keybinds", "toggle"] },
        { "id": "ocr-mixed", "title": "Copy Text from Screen", "detail": "Japanese + English OCR", "keywords": "ocr screenshot recognize scan japanese english", "icon": "edit-copy-symbolic", "command": [root.controller.helperRoot + "/cozy-capture", "ocr"], "detached": true },
        { "id": "ocr-japanese", "title": "Copy Japanese Text", "detail": "Horizontal Japanese OCR", "keywords": "ocr screenshot recognize scan 日本語", "icon": "edit-copy-symbolic", "command": [root.controller.helperRoot + "/cozy-capture", "ocr-japanese"], "detached": true },
        { "id": "ocr-vertical", "title": "Copy Vertical Japanese Text", "detail": "Vertical Japanese OCR", "keywords": "ocr screenshot recognize scan japanese vertical 縦書き", "icon": "edit-copy-symbolic", "command": [root.controller.helperRoot + "/cozy-capture", "ocr-vertical"], "detached": true },
        { "id": "quiet", "title": "Toggle Quiet Mode", "detail": "Pause ordinary notification interruptions", "keywords": "notifications do not disturb", "icon": "notifications-disabled-symbolic", "command": ["qs", "ipc", "call", "notifications", "toggle"] },
        { "id": "cozy-mode", "title": "Use Cozy Mode", "detail": "Restore the normal desktop presentation", "keywords": "normal default", "icon": "weather-clear-night-symbolic", "command": [root.controller.helperRoot + "/cozy-mode", "set", "cozy"] },
        { "id": "focus-mode", "title": "Use Focus Mode", "detail": "Reduce motion and interruptions", "keywords": "work concentrate", "icon": "preferences-system-time-symbolic", "command": [root.controller.helperRoot + "/cozy-mode", "set", "focus"] },
        { "id": "game-mode", "title": "Use Gaming Mode", "detail": "Apply the low-overhead presentation", "keywords": "performance games", "icon": "applications-games-symbolic", "command": [root.controller.helperRoot + "/cozy-mode", "set", "game"] }
    ]
    readonly property var results: buildResults()
    readonly property var selectedResult: results[selectedIndex] || null

    onSelectedResultChanged: {
        if (!selectedResult || selectedResult.sceneId !== confirmDeleteId)
            confirmDeleteId = "";
    }
    onResultsChanged: selectedIndex = Math.max(0, Math.min(selectedIndex, results.length - 1))
    onVisibleChanged: confirmDeleteId = ""

    function normalizeText(value) {
        return String(value || "").toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "");
    }

    function fuzzyFieldScore(value, needle) {
        const text = root.normalizeText(value);
        if (text.length === 0)
            return 10000;
        if (text === needle)
            return 0;
        if (text.startsWith(needle))
            return 4 + Math.min(8, text.length - needle.length) * 0.08;
        const words = text.split(/[\s._-]+/).filter(function(word) { return word.length > 0; });
        const wordIndex = words.findIndex(function(word) { return word.startsWith(needle); });
        if (wordIndex >= 0)
            return 9 + wordIndex * 0.5;
        const containedAt = text.indexOf(needle);
        if (containedAt >= 0)
            return 16 + containedAt * 0.18;

        let textIndex = 0;
        let previousMatch = -1;
        let gaps = 0;
        let firstMatch = -1;
        let boundaryMatches = 0;
        for (let needleIndex = 0; needleIndex < needle.length; needleIndex++) {
            const found = text.indexOf(needle.charAt(needleIndex), textIndex);
            if (found < 0)
                return 10000;
            if (firstMatch < 0)
                firstMatch = found;
            if (previousMatch >= 0)
                gaps += found - previousMatch - 1;
            if (found === 0 || /[\s._-]/.test(text.charAt(found - 1)))
                boundaryMatches += 1;
            previousMatch = found;
            textIndex = found + 1;
        }
        return 31 + firstMatch * 0.35 + gaps * 0.9 - boundaryMatches * 1.6;
    }

    function matchScore(application, needle) {
        if (needle.length === 0)
            return 0;
        const tokens = needle.split(/\s+/).filter(function(token) { return token.length > 0; });
        const name = root.normalizeText(application.name);
        const generic = root.normalizeText(application.genericName);
        const keywords = root.normalizeText(application.keywords.join(" "));
        const comment = root.normalizeText(application.comment);
        const identifier = root.normalizeText(application.id.replace(/\.desktop$/, ""));
        const wholeNameScore = root.fuzzyFieldScore(name, needle);
        let total = wholeNameScore < 10000 ? wholeNameScore * 0.35 : 0;

        for (let index = 0; index < tokens.length; index++) {
            const token = tokens[index];
            const tokenScore = Math.min(
                root.fuzzyFieldScore(name, token),
                root.fuzzyFieldScore(generic, token) + 3,
                root.fuzzyFieldScore(keywords, token) + 5,
                root.fuzzyFieldScore(identifier, token) + 6,
                root.fuzzyFieldScore(comment, token) + 9
            );
            if (tokenScore >= 10000)
                return 10000;
            total += tokenScore;
        }
        return total;
    }

    function usageScore(application) {
        const usage = root.controller.usage(application.id);
        const count = Number(usage.count || 0);
        const age = Math.max(0, Math.floor(Date.now() / 1000) - Number(usage.last_used || 0));
        const frequency = Math.min(12, Math.log(count + 1) * 3.2);
        const recency = age < 86400 ? 10 : age < 604800 ? 7 : age < 2592000 ? 3 : 0;
        return frequency + recency;
    }

    function usageHint(application) {
        const usage = root.controller.usage(application.id);
        const age = Math.max(0, Math.floor(Date.now() / 1000) - Number(usage.last_used || 0));
        if (Number(usage.last_used || 0) > 0 && age < 86400)
            return "recent";
        if (Number(usage.count || 0) >= 4)
            return "frequent";
        return "";
    }

    function genericScore(entry, needle) {
        if (needle.length === 0)
            return 0;
        const tokens = needle.split(/\s+/).filter(function(token) { return token.length > 0; });
        let total = 0;
        for (let index = 0; index < tokens.length; index++) {
            const score = Math.min(
                root.fuzzyFieldScore(entry.title, tokens[index]),
                root.fuzzyFieldScore(entry.detail, tokens[index]) + 4,
                root.fuzzyFieldScore(entry.keywords || "", tokens[index]) + 6
            );
            if (score >= 10000)
                return 10000;
            total += score;
        }
        return total;
    }

    function filterApplications() {
        const needle = root.normalizeText(root.query.trim());
        const matches = DesktopEntries.applications.values.map(function(application) {
            return {
                "application": application,
                "match": root.matchScore(application, needle),
                "usage": root.usageScore(application)
            };
        }).filter(function(result) {
            return needle.length === 0 || result.match < 10000;
        });

        matches.sort(function(left, right) {
            if (needle.length > 0) {
                const scoreDifference = (left.match - Math.min(10, left.usage * 0.45))
                    - (right.match - Math.min(10, right.usage * 0.45));
                if (scoreDifference !== 0)
                    return scoreDifference;
            } else if (left.usage !== right.usage) {
                return right.usage - left.usage;
            }
            return left.application.name.localeCompare(right.application.name);
        });
        return matches.slice(0, root.resultLimit).map(function(result) { return result.application; });
    }

    function buildResults() {
        const needle = root.normalizeText(root.query.trim());
        let values = [];
        if (root.activeMode === "all" || root.activeMode === "apps") {
            DesktopEntries.applications.values.forEach(function(application) {
                const match = root.matchScore(application, needle);
                if (needle.length === 0 || match < 10000) {
                    const usage = root.usageScore(application);
                    values.push({ "kind": "application", "title": application.name,
                        "detail": application.genericName || application.comment || "Application",
                        "icon": application.icon, "hint": root.usageHint(application),
                        "application": application,
                        "score": needle.length > 0 ? match - Math.min(10, usage * 0.45) : 12 - usage });
                }
            });
        }
        if (root.activeMode === "windows" || root.activeMode === "all" && needle.length > 0) {
            Hyprland.toplevels.values.forEach(function(window, index) {
                if (window.workspace === null)
                    return;
                const appId = window.wayland ? String(window.wayland.appId || "") : "";
                const entry = appId.length > 0 ? DesktopEntries.heuristicLookup(appId) : null;
                const name = entry ? entry.name : appId;
                const score = root.genericScore({ "title": name, "detail": window.title || "",
                    "keywords": appId }, needle);
                if (needle.length === 0 || score < 10000)
                    values.push({ "kind": "window", "title": window.title || name,
                        "detail": name + " · " + (window.workspace.id > 0
                            ? "Workspace " + window.workspace.id : "Drop-down"),
                        "icon": entry && entry.icon ? entry.icon : appId, "hint": "switch to",
                        "address": window.address,
                        // Going back to an open window beats opening another one.
                        "score": needle.length > 0 ? score - 12 : index });
            });
        }
        if ((needle.length > 0 || root.activeMode !== "all")
                && (root.activeMode === "all" || root.activeMode === "settings")) {
            root.settingsEntries.forEach(function(entry) {
                const score = root.genericScore(entry, needle);
                if (needle.length === 0 || score < 10000)
                    values.push({ "kind": "setting", "title": entry.title, "detail": entry.detail,
                        "icon": "preferences-system-symbolic", "hint": "setting", "page": entry.page, "score": score + 1 });
            });
        }
        if ((needle.length > 0 || root.activeMode !== "all")
                && (root.activeMode === "all" || root.activeMode === "actions")) {
            root.actionEntries.forEach(function(entry) {
                const score = root.genericScore(entry, needle);
                if (needle.length === 0 || score < 10000)
                    values.push({ "kind": "action", "title": entry.title, "detail": entry.detail,
                        "icon": entry.icon, "hint": "action", "command": entry.command,
                        "detached": entry.detached === true, "score": score + 2 });
            });
        }
        if (root.activeMode === "all" || root.activeMode === "files") {
            root.controller.recentFiles.forEach(function(file, index) {
                const entry = { "title": file.name, "detail": file.folder + " · " + file.path, "keywords": file.path };
                const score = root.genericScore(entry, needle);
                if (needle.length === 0 || score < 10000)
                    values.push({ "kind": "file", "title": file.name, "detail": entry.detail,
                        "icon": "text-x-generic-symbolic", "hint": "recent", "uri": file.uri,
                        "score": needle.length > 0 ? score + 3 : root.activeMode === "all" ? 11.9 + index * 0.005 : index });
            });
        }
        if (root.activeMode === "scenes" || root.activeMode === "all" && needle.length > 0) {
            root.controller.scenes.forEach(function(scene) {
                const score = root.genericScore({ "title": scene.name,
                    "detail": "Scene · " + scene.summary, "keywords": scene.keywords }, needle);
                if (needle.length === 0 || score < 10000)
                    values.push({ "kind": "scene", "title": scene.name, "detail": scene.summary,
                        "icon": "view-grid-symbolic", "hint": "scene", "detached": true,
                        "sceneId": scene.id, "shape": scene.shape || [], "score": score - 3 });
            });
            const deleting = root.query.match(/^\s*delete scene(?:\s+(.*))?$/i);
            if (deleting) {
                const wanted = root.normalizeText((deleting[1] || "").trim());
                root.controller.scenes.forEach(function(scene) {
                    const score = root.genericScore({ "title": scene.name, "detail": "" }, wanted);
                    if (score < 10000)
                        values.push({ "kind": "scene-delete", "title": "Delete scene “" + scene.name + "”",
                            "detail": scene.summary, "icon": "user-trash-symbolic", "hint": "delete",
                            "sceneId": scene.id, "score": score - 20 });
                });
            } else if (needle.length > 0 && root.controller.scenes.length > 0) {
                const score = root.genericScore({ "title": "Delete scene…", "detail": "",
                    "keywords": "remove layout" }, needle);
                if (score < 10000)
                    values.push({ "kind": "scene-prompt", "title": "Delete scene…",
                        "detail": "Choose a saved scene to remove", "icon": "user-trash-symbolic",
                        "hint": "scene", "prompt": "delete scene ", "score": score + 3 });
            }
            const saveName = root.sceneSaveName();
            if (saveName.length > 0) {
                const replace = root.controller.scenes.some(function(scene) {
                    return scene.name.toLowerCase() === saveName.toLowerCase();
                });
                values.push({ "kind": "scene-save", "title": (replace ? "Replace scene “" : "Save scene “") + saveName + "”",
                    "detail": replace ? "Overwrite it with the windows on this workspace" : "Remember the windows on this workspace",
                    "icon": "document-save-symbolic", "hint": "save", "sceneName": saveName,
                    "replace": replace, "score": -20 });
            } else if (!deleting) {
                const score = root.genericScore({ "title": "Save scene…", "detail": "",
                    "keywords": "layout windows workspace" }, needle);
                if (needle.length === 0 || score < 10000)
                    values.push({ "kind": "scene-prompt", "title": "Save scene…",
                        "detail": "Remember the windows on this workspace", "icon": "document-save-symbolic",
                        "hint": "scene", "prompt": "save scene ", "score": score + 2 });
            }
        }
        const calculation = root.controller.calculation;
        const expression = root.query.trim().replace(/^=/, "").trim();
        if ((root.activeMode === "all" || root.activeMode === "actions")
                && calculation.valid && calculation.expression === expression) {
            values.push({ "kind": "calculation", "title": calculation.result,
                "detail": calculation.expression + " = " + calculation.result,
                "icon": "accessories-calculator-symbolic", "hint": "copy",
                "value": calculation.result, "score": -20 });
        }
        const timer = root.timers.parse(root.query);
        if (timer !== null && (root.activeMode === "all" || root.activeMode === "actions"))
            values.push({ "kind": "timer", "title": "Start a " + root.timers.describe(timer.seconds) + " timer",
                "detail": (timer.label === "Timer" ? "" : timer.label + " · ") + "counts down in the clock",
                "icon": "alarm-symbolic", "hint": "start", "timer": timer, "score": -30 });
        if (needle.length > 0 && root.timers.timers.length > 0) {
            root.timers.timers.forEach(function(running) {
                if ("timer".startsWith(needle) || root.normalizeText(running.label).startsWith(needle))
                    values.push({ "kind": "timer-cancel", "title": "Cancel the " + running.label.toLowerCase()
                        + (running.label === "Timer" ? "" : " timer"),
                        "detail": root.timers.clock(root.timers.remaining(running)) + " left",
                        "icon": "alarm-symbolic", "hint": "cancel", "timerId": running.id, "score": -25 });
            });
        }
        values.sort(function(left, right) {
            if (left.score !== right.score)
                return left.score - right.score;
            return left.title.localeCompare(right.title);
        });
        return values.slice(0, root.resultLimit);
    }

    function sceneSaveName() {
        const match = root.query.match(/^\s*save scene\s+(.+)$/i);
        return match ? match[1].trim().replace(/^-+/, "").slice(0, 48).trim() : "";
    }

    function activate(result) {
        if (!result || root.launchBusy)
            return;
        if (result.kind === "scene-prompt") {
            root.query = result.prompt;
            searchInput.forceActiveFocus();
            searchInput.cursorPosition = searchInput.text.length;
            return;
        }
        if (result.kind === "timer" || result.kind === "timer-cancel") {
            if (result.kind === "timer")
                root.timers.start(result.timer.label, result.timer.seconds);
            else
                root.timers.cancel(result.timerId);
            root.close();
            return;
        }
        if (result.kind === "window") {
            root.close();
            Qt.callLater(function() {
                Hyprland.dispatch('hl.dsp.focus({ window = "address:0x' + result.address + '" })');
            });
            return;
        }
        if (result.kind === "scene-delete") {
            root.controller.deleteScene(result.sceneId);
            return;
        }
        let command = [root.controller.helperPath, "execute"];
        if (result.detached === true)
            command.push("--detach");
        if (result.kind === "application") {
            command = command.concat(["application", result.application.id]);
        } else if (result.kind === "setting") {
            command = command.concat(["setting", result.page]);
        } else if (result.kind === "file") {
            command = command.concat(["file", result.uri]);
        } else if (result.kind === "calculation") {
            command = command.concat(["copy", result.value]);
        } else if (result.kind === "action") {
            command = command.concat(["command", result.title, "--"]).concat(result.command);
        } else if (result.kind === "scene") {
            command = command.concat(["command", result.title, "--",
                root.controller.sceneHelperPath, "open", "--notify", result.sceneId]);
        } else if (result.kind === "scene-save") {
            command = command.concat(["command", result.title, "--",
                root.controller.sceneHelperPath, "save", "--notify"]);
            if (result.replace)
                command.push("--replace");
            command.push(result.sceneName);
        } else {
            return;
        }
        root.pendingResult = result;
        root.launchError = "";
        root.processError = "";
        root.launchDismissed = false;
        root.launchBusy = true;
        if (result.detached === true)
            root.visible = false;
        launchProcess.exec(command);
    }

    function deleteSelectedScene() {
        const result = root.selectedResult;
        if (!result || result.kind !== "scene" || root.launchBusy)
            return false;
        if (root.confirmDeleteId !== result.sceneId) {
            root.confirmDeleteId = result.sceneId;
        } else {
            root.confirmDeleteId = "";
            root.controller.deleteScene(result.sceneId);
        }
        return true;
    }

    function launchSelected() {
        if (root.results.length > 0)
            root.activate(root.results[root.selectedIndex]);
    }

    function open(searchText) {
        if (launchProcess.running)
            return;
        root.controller.refresh();
        root.launchError = "";
        root.launchBusy = false;
        root.pendingResult = null;
        query = searchText || "";
        activeMode = "all";
        selectedIndex = 0;
        visible = true;
        searchInput.forceActiveFocus();
    }

    function close() {
        if (launchProcess.running)
            launchDismissed = true;
        visible = false;
        launchError = "";
    }

    function cycleMode(direction) {
        const current = root.modes.indexOf(root.activeMode);
        root.activeMode = root.modes[(current + direction + root.modes.length) % root.modes.length];
        root.selectedIndex = 0;
    }

    screen: targetScreen
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusiveZone: 0
    color: Theme.scrim
    visible: false
    WlrLayershell.namespace: "cozy-launcher-flat"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    Shortcut { sequence: "Escape"; onActivated: root.close() }
    TapHandler { onTapped: root.close() }

    Process {
        id: launchProcess
        stderr: StdioCollector {
            onStreamFinished: {
                root.processError = text.trim().replace(/^cozy-launcher:\s*/, "");
            }
        }
        onExited: function(exitCode) {
            root.launchBusy = false;
            if (exitCode === 0) {
                if (root.pendingResult !== null && root.pendingResult.kind === "application")
                    root.controller.record(root.pendingResult.application.id);
                root.pendingResult = null;
                root.close();
                return;
            }
            if (root.launchDismissed) {
                root.pendingResult = null;
                return;
            }
            root.launchError = root.processError.length > 0
                ? root.processError : "The selected item could not be opened.";
            root.visible = true;
            searchInput.forceActiveFocus();
        }
    }

    OverlaySurface {
        id: drawer
        shown: root.visible
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.round(parent.height * 0.18)
        width: Math.min(740, parent.width - 48)
        height: 66 + 46 + Math.max(96, resultsColumn.height
            + (launchFeedback.visible ? launchFeedback.height + Theme.spaceSm : 0)) + Theme.spaceSm * 2
        radius: Theme.radiusLarge

        Item {
            id: searchRow
            anchors.left: parent.left
            anchors.right: parent.right
            height: 66

            Icon {
                id: searchMark
                anchors.left: parent.left
                anchors.leftMargin: Theme.spaceXl
                anchors.verticalCenter: parent.verticalCenter
                name: "search"
                size: 19
                color: Theme.accent
            }

                TextInput {
                    id: searchInput
                    anchors.left: searchMark.right
                    anchors.leftMargin: Theme.spaceMd
                    anchors.right: parent.right
                    anchors.rightMargin: Theme.spaceXl
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.query
                    color: Theme.text
                    selectionColor: Theme.accent
                    selectedTextColor: Theme.background
                    font.family: Theme.fontFamily
                    font.weight: Theme.bodyWeight
                    font.pixelSize: Theme.fontSize(20)
                    onTextChanged: {
                        root.query = text;
                        root.selectedIndex = 0;
                        root.launchError = "";
                        calculatorDebounce.restart();
                    }

                    Keys.onPressed: function(event) {
                        if (event.key === Qt.Key_Escape) {
                            root.close();
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Down) {
                            root.selectedIndex = Math.min(Math.max(0, root.results.length - 1), root.selectedIndex + 1);
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Up) {
                            root.selectedIndex = Math.max(0, root.selectedIndex - 1);
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                            root.launchSelected();
                            event.accepted = true;
                        } else if ((event.modifiers & Qt.ControlModifier)
                                && event.key >= Qt.Key_1 && event.key < Qt.Key_1 + root.resultLimit) {
                            const picked = event.key - Qt.Key_1;
                            if (picked < root.results.length) {
                                root.selectedIndex = picked;
                                root.launchSelected();
                            }
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Delete && searchInput.selectedText.length === 0
                                && searchInput.cursorPosition === searchInput.text.length) {
                            event.accepted = root.deleteSelectedScene();
                        } else if (event.key === Qt.Key_Tab) {
                            root.cycleMode(event.modifiers & Qt.ShiftModifier ? -1 : 1);
                            event.accepted = true;
                        }
                    }
                }

                Text {
                    anchors.left: searchInput.left
                    anchors.verticalCenter: parent.verticalCenter
                    visible: searchInput.text.length === 0
                    text: "Open, run, or calculate"
                    color: Theme.textMuted
                    opacity: 0.6
                    font.family: Theme.fontFamily
                    font.weight: Theme.bodyWeight
                    font.pixelSize: Theme.fontSize(20)
                }

            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: 1
                color: Theme.border
            }
        }

        Column {
            anchors.top: searchRow.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: Theme.spaceSm
            spacing: Theme.spaceSm

            Rectangle {
                id: launchFeedback
                width: parent.width
                height: visible ? 48 : 0
                visible: root.launchBusy || root.launchError.length > 0
                radius: Theme.radiusMedium
                color: root.launchError.length > 0 ? Theme.withAlpha(Theme.danger, "18") : Theme.surface
                border.width: 1
                border.color: root.launchError.length > 0 ? Theme.withAlpha(Theme.danger, "65") : Theme.border

                Column {
                    anchors.left: parent.left
                    anchors.leftMargin: Theme.spaceLg
                    anchors.right: parent.right
                    anchors.rightMargin: Theme.spaceLg
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2

                    Text {
                        width: parent.width
                        elide: Text.ElideRight
                        text: root.launchBusy
                            ? "Opening " + (root.pendingResult ? root.pendingResult.title : "selection") + "…"
                            : "Couldn’t open " + (root.pendingResult ? root.pendingResult.title : "that selection")
                        color: root.launchError.length > 0 ? Theme.danger : Theme.text
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize(11)
                        font.weight: Theme.strongWeight
                    }

                    Text {
                        width: parent.width
                        elide: Text.ElideRight
                        visible: root.launchError.length > 0
                        text: root.launchError
                        color: Theme.textMuted
                        font.family: Theme.fontFamily
                        font.weight: Theme.bodyWeight
                        font.pixelSize: Theme.fontSize(9)
                    }
                }
            }

            Column {
                id: resultsColumn
                width: parent.width
                spacing: 2

                Repeater {
                    model: root.results

                    LauncherResult {
                        required property int index
                        required property var modelData
                        icon: modelData && modelData.icon ? String(modelData.icon) : ""
                        title: modelData && modelData.title ? String(modelData.title) : ""
                        detail: modelData && modelData.kind === "scene" && modelData.sceneId === root.confirmDeleteId
                            ? "Press Delete again to remove this scene"
                            : modelData && modelData.detail ? String(modelData.detail) : ""
                        hint: modelData && modelData.hint ? String(modelData.hint) : ""
                        selected: index === root.selectedIndex
                        position: index + 1
                        shape: modelData && modelData.kind === "scene" ? modelData.shape : []
                        onHighlighted: root.selectedIndex = index
                        onActivated: root.activate(modelData)
                    }
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: root.results.length === 0
                    text: "Nothing here yet — try another thought"
                    color: Theme.textMuted
                    font.family: Theme.fontFamily
                    font.weight: Theme.bodyWeight
                    font.pixelSize: Theme.fontSize(12)
                    topPadding: Theme.spaceXl
                }
            }
        }

        Item {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: 46

            Rectangle {
                width: parent.width
                height: 1
                color: Theme.border
            }

            Row {
                anchors.left: parent.left
                anchors.leftMargin: Theme.spaceMd
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2

                Repeater {
                    model: root.modes

                    Rectangle {
                        required property int index
                        required property string modelData
                        width: modeText.implicitWidth + Theme.spaceLg
                        height: 26
                        radius: Math.min(height / 2, Theme.radiusSmall)
                        color: root.activeMode === modelData ? Theme.accentSoft : "transparent"

                        Text {
                            id: modeText
                            anchors.centerIn: parent
                            text: modelData.charAt(0).toUpperCase() + modelData.slice(1)
                            color: root.activeMode === modelData ? Theme.accent : Theme.textMuted
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize(11)
                            font.weight: Theme.mediumWeight
                        }

                        TapHandler {
                            onTapped: {
                                root.activeMode = modelData;
                                root.selectedIndex = 0;
                                searchInput.forceActiveFocus();
                            }
                        }
                    }
                }
            }

            Row {
                anchors.right: parent.right
                anchors.rightMargin: Theme.spaceLg
                anchors.verticalCenter: parent.verticalCenter
                spacing: Theme.spaceMd

                KeyCap { key: "Tab"; label: "filter" }
                KeyCap {
                    visible: root.selectedResult !== null && root.selectedResult !== undefined
                        && root.selectedResult.kind === "scene"
                    key: "Del"
                    label: "delete"
                }
                KeyCap {
                    key: "↵"
                    label: root.launchBusy ? "opening…" : root.launchError.length > 0 ? "retry" : "open"
                    bright: true
                }
            }
        }
    }

    Timer {
        id: calculatorDebounce
        interval: 90
        repeat: false
        onTriggered: root.controller.calculate(root.query)
    }
}
