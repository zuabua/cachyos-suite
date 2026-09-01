pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import Quickshell
import "../theme"

PopupWindow {
    id: root

    required property Item anchorItem
    required property var notificationService
    required property var historyController
    property var expandedGroups: ({})
    property int ageEpoch: 0
    property int selectedIndex: -1
    readonly property var notifications: historyController.history
    readonly property var groups: groupNotifications(notifications)
    readonly property var navigationEntries: buildNavigationEntries(groups, expandedGroups)
    readonly property int applicationCount: groups.length
    signal quietToggleRequested()

    function open() {
        root.historyController.markAllRead();
        clearAction.reset();
        root.visible = true;
        root.selectedIndex = root.navigationEntries.length > 0 ? 0 : -1;
        Qt.callLater(function() {
            keyboardFocus.forceActiveFocus();
            root.ensureSelectedVisible();
        });
    }

    function close() {
        clearAction.reset();
        root.visible = false;
    }

    function requestClearAll() {
        if (root.notifications.length === 0)
            return;
        clearAction.request();
    }

    function groupNotifications(items) {
        const groups = [];
        const indexes = {};
        for (let index = 0; index < items.length; index++) {
            const item = items[index];
            const key = item.desktopEntry || item.appName || "Notification";
            if (indexes[key] === undefined) {
                indexes[key] = groups.length;
                groups.push({ "key": key, "appName": item.appName || "Notification", "items": [item] });
            } else {
                groups[indexes[key]].items.push(item);
            }
        }
        return groups;
    }

    function buildNavigationEntries(groupsValue, expandedValue) {
        const entries = [];
        for (let groupIndex = 0; groupIndex < groupsValue.length; ++groupIndex) {
            const group = groupsValue[groupIndex];
            if (group.items.length > 1)
                entries.push({ "type": "group", "groupKey": group.key, "group": group });
            const visibleItems = expandedValue[group.key] ? group.items : group.items.slice(0, 1);
            for (let itemIndex = 0; itemIndex < visibleItems.length; ++itemIndex) {
                entries.push({ "type": "notification", "groupKey": group.key,
                    "group": group, "notification": visibleItems[itemIndex] });
            }
        }
        return entries;
    }

    function toggleGroup(key, expanded) {
        const next = Object.assign({}, root.expandedGroups);
        next[key] = expanded === undefined ? !next[key] : expanded;
        root.expandedGroups = next;
    }

    function groupEntryIndex(key) {
        for (let index = 0; index < root.navigationEntries.length; ++index) {
            const entry = root.navigationEntries[index];
            if (entry.type === "group" && entry.groupKey === key)
                return index;
        }
        return -1;
    }

    function ensureSelectedVisible() {
        if (root.selectedIndex >= 0 && root.selectedIndex < root.navigationEntries.length)
            notificationList.positionViewAtIndex(root.selectedIndex, ListView.Contain);
    }

    function select(index) {
        if (root.navigationEntries.length === 0) {
            root.selectedIndex = -1;
            return;
        }
        root.selectedIndex = Math.max(0, Math.min(root.navigationEntries.length - 1, index));
        clearAction.reset();
        root.ensureSelectedVisible();
    }

    function selectedEntry() {
        return root.selectedIndex >= 0 && root.selectedIndex < root.navigationEntries.length
            ? root.navigationEntries[root.selectedIndex] : null;
    }

    function actionList(notification) {
        return (notification.actions || []).filter(function(action) {
            return String(action.text || action.identifier || "").trim().length > 0
                && typeof action.invoke === "function";
        });
    }

    function invokeAction(notification, actionIndex) {
        const actions = root.actionList(notification);
        if (actionIndex < 0 || actionIndex >= actions.length)
            return;
        actions[actionIndex].invoke();
        root.close();
    }

    function activateSelected(actionIndex) {
        const entry = root.selectedEntry();
        if (entry === null)
            return;
        if (entry.type === "group") {
            root.toggleGroup(entry.groupKey);
            Qt.callLater(function() {
                root.selectedIndex = Math.max(0, root.groupEntryIndex(entry.groupKey));
                root.ensureSelectedVisible();
            });
        } else {
            root.invokeAction(entry.notification, actionIndex || 0);
        }
    }

    function dismissSelected() {
        const entry = root.selectedEntry();
        if (entry !== null && entry.type === "notification")
            root.historyController.dismiss(entry.notification);
    }

    function collapseSelectedGroup() {
        const entry = root.selectedEntry();
        if (entry === null)
            return;
        if (!root.expandedGroups[entry.groupKey]) {
            const headerIndex = root.groupEntryIndex(entry.groupKey);
            if (headerIndex >= 0)
                root.select(headerIndex);
            return;
        }
        const key = entry.groupKey;
        root.toggleGroup(key, false);
        Qt.callLater(function() {
            root.selectedIndex = Math.max(0, root.groupEntryIndex(key));
            root.ensureSelectedVisible();
        });
    }

    function expandSelectedGroup() {
        const entry = root.selectedEntry();
        if (entry !== null && entry.type === "group" && !root.expandedGroups[entry.groupKey])
            root.toggleGroup(entry.groupKey, true);
    }

    function statusText() {
        const count = root.notifications.length;
        if (count === 0)
            return "all quiet";
        return count + (count === 1 ? " notification" : " notifications")
            + " from " + root.applicationCount
            + (root.applicationCount === 1 ? " app" : " apps");
    }

    onNavigationEntriesChanged: {
        if (root.navigationEntries.length === 0)
            root.selectedIndex = -1;
        else
            root.selectedIndex = Math.max(0, Math.min(root.navigationEntries.length - 1, root.selectedIndex));
        Qt.callLater(root.ensureSelectedVisible);
    }

    anchor.item: anchorItem
    anchor.edges: Edges.Bottom | Edges.Right
    anchor.gravity: Edges.Bottom | Edges.Left
    anchor.margins.top: Theme.spaceXl + 6
    implicitWidth: 340
    implicitHeight: 440
    color: "transparent"
    grabFocus: true

    Timer { interval: 60000; repeat: true; running: root.visible; onTriggered: root.ageEpoch++ }

    FocusScope {
        id: keyboardFocus
        anchors.fill: parent
        focus: root.visible

        Keys.onPressed: function(event) {
            if (event.key === Qt.Key_Escape) {
                if (clearAction.armed) clearAction.reset();
                else root.close();
            } else if (event.key === Qt.Key_Down || event.key === Qt.Key_J) {
                root.select(root.selectedIndex + 1);
            } else if (event.key === Qt.Key_Up || event.key === Qt.Key_K) {
                root.select(root.selectedIndex - 1);
            } else if (event.key === Qt.Key_Left) {
                root.collapseSelectedGroup();
            } else if (event.key === Qt.Key_Right) {
                root.expandSelectedGroup();
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter
                    || event.key === Qt.Key_Space || event.key === Qt.Key_1) {
                root.activateSelected(0);
            } else if (event.key === Qt.Key_2) {
                root.activateSelected(1);
            } else if (event.key === Qt.Key_Delete) {
                if (event.modifiers & Qt.ControlModifier) root.requestClearAll();
                else root.dismissSelected();
            } else if (event.key === Qt.Key_Q) {
                root.quietToggleRequested();
            } else {
                return;
            }
            event.accepted = true;
        }

        PopoverSurface {
            shown: root.visible
            anchors.fill: parent
            Column {
                anchors.fill: parent
                anchors.margins: Theme.spaceLg
                spacing: Theme.spaceMd

                Item {
                    width: parent.width
                    height: 32
                    Text {
                        anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter
                        text: "Notifications"; color: Theme.text; font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize(16); font.weight: Theme.strongWeight
                    }
                    Rectangle {
                        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                        width: quietLabel.implicitWidth + Theme.spaceLg; height: 28
                        radius: Theme.styledRadius(14, Theme.radiusSmall)
                        color: root.notificationService.quiet ? Theme.accentSoft : Theme.surface
                        border.width: 1
                        border.color: root.notificationService.quiet ? Theme.accentBorder : Theme.border
                        Accessible.role: Accessible.Button
                        Accessible.name: root.notificationService.quiet ? "Disable Quiet mode" : "Enable Quiet mode"
                        Text {
                            id: quietLabel; anchors.centerIn: parent
                            text: root.notificationService.quiet ? "quiet on" : "quiet"
                            color: root.notificationService.quiet ? Theme.accent : Theme.textMuted
                            font.family: Theme.fontFamily; font.pixelSize: Theme.fontSize(10); font.weight: Theme.strongWeight
                        }
                        TapHandler { onTapped: root.quietToggleRequested() }
                    }
                }

                Item {
                    width: parent.width
                    height: 20
                    Text {
                        anchors.left: parent.left; text: root.statusText(); color: Theme.textMuted
                        font.family: Theme.monoFamily; font.pixelSize: Theme.fontSize(9); font.weight: Theme.strongWeight
                    }
                    ConfirmationAction {
                        id: clearAction
                        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                        visible: root.notifications.length > 0
                        label: "clear all"
                        confirmationLabel: "confirm clear"
                        armedColor: Theme.withAlpha(Theme.danger, "25")
                        height: 22
                        onConfirmed: {
                            root.historyController.clearHistory();
                            root.selectedIndex = -1;
                        }
                    }
                }

                ScrollableList {
                    id: notificationList
                    width: parent.width
                    height: parent.height - 32 - 20 - 18 - Theme.spaceMd * 3
                    model: root.navigationEntries
                    currentIndex: root.selectedIndex
                    delegate: Item {
                        id: entryDelegate
                        required property int index
                        required property var modelData
                        readonly property bool selected: index === root.selectedIndex
                        width: notificationList.width
                        height: modelData.type === "group" ? 28 : notificationCard.height

                        Rectangle {
                            visible: entryDelegate.modelData.type === "group"
                            anchors.fill: parent
                            radius: Theme.styledRadius(10, Theme.radiusSmall)
                            color: entryDelegate.selected ? Theme.surfaceHover
                                : groupHover.hovered ? Theme.surfaceHover : "transparent"
                            border.width: entryDelegate.selected ? 1 : 0; border.color: Theme.accentBorder
                            Accessible.role: Accessible.Button
                            Accessible.name: entryDelegate.modelData.type === "group"
                                ? entryDelegate.modelData.group.appName + ", "
                                    + entryDelegate.modelData.group.items.length + " notifications, "
                                    + (root.expandedGroups[entryDelegate.modelData.groupKey] ? "expanded" : "collapsed") : ""
                            Text {
                                anchors.left: parent.left; anchors.leftMargin: Theme.spaceSm
                                anchors.verticalCenter: parent.verticalCenter
                                text: entryDelegate.modelData.type === "group" ? entryDelegate.modelData.group.appName : ""
                                color: entryDelegate.selected ? Theme.text : Theme.textMuted
                                font.family: Theme.fontFamily; font.pixelSize: Theme.fontSize(10); font.weight: Theme.strongWeight
                            }
                            Text {
                                anchors.right: parent.right; anchors.rightMargin: Theme.spaceSm
                                anchors.verticalCenter: parent.verticalCenter
                                text: entryDelegate.modelData.type === "group"
                                    ? entryDelegate.modelData.group.items.length + "  "
                                        + (root.expandedGroups[entryDelegate.modelData.groupKey] ? "⌃" : "⌄") : ""
                                color: Theme.textMuted; font.family: Theme.monoFamily; font.weight: Theme.bodyWeight; font.pixelSize: Theme.fontSize(9)
                            }
                            HoverHandler { id: groupHover }
                            TapHandler {
                                onTapped: {
                                    root.select(entryDelegate.index);
                                    root.toggleGroup(entryDelegate.modelData.groupKey);
                                }
                            }
                        }

                        NotificationCard {
                            id: notificationCard
                            visible: entryDelegate.modelData.type === "notification"
                            width: parent.width
                            notification: entryDelegate.modelData.type === "notification"
                                ? entryDelegate.modelData.notification : ({})
                            selected: entryDelegate.selected
                            age: {
                                root.ageEpoch;
                                return entryDelegate.modelData.type === "notification"
                                    ? root.historyController.ageLabel(entryDelegate.modelData.notification.timestamp) : "now";
                            }
                            onHighlighted: root.select(entryDelegate.index)
                            onDismissed: root.historyController.dismiss(entryDelegate.modelData.notification)
                        }
                    }

                    Item {
                        anchors.fill: parent
                        visible: root.notifications.length === 0
                        Column {
                            anchors.centerIn: parent; spacing: Theme.spaceSm
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter; text: "○"; color: Theme.sage
                                font.family: Theme.monoFamily; font.weight: Theme.bodyWeight; font.pixelSize: Theme.fontSize(24)
                            }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: "Nothing asking for you"; color: Theme.textMuted
                                font.family: Theme.fontFamily; font.weight: Theme.bodyWeight; font.pixelSize: Theme.fontSize(12)
                            }
                        }
                    }
                }

                Text {
                    width: parent.width; height: 18
                    verticalAlignment: Text.AlignVCenter; horizontalAlignment: Text.AlignHCenter
                    text: "↑↓ navigate   ←→ groups   Enter open   1/2 actions   Del dismiss"
                    color: Theme.textMuted; opacity: 0.68
                    font.family: Theme.monoFamily; font.weight: Theme.bodyWeight; font.pixelSize: Theme.fontSize(8)
                }
            }
        }
    }
}
