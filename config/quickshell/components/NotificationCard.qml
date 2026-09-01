pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Services.Notifications
import "../theme"

Rectangle {
    id: root

    required property var notification
    property string age: "now"
    property bool toast: false
    property bool selected: false
    signal dismissed()
    signal actionInvoked()
    signal highlighted()

    readonly property bool critical: Number(notification.urgency) === Number(NotificationUrgency.Critical)
    readonly property var availableActions: (notification.actions || []).filter(function(action) {
        return root.actionLabel(action).length > 0 && typeof action.invoke === "function";
    })
    readonly property int visibleActionCount: Math.min(2, availableActions.length)
    readonly property string unavailableReason: notification.restored
        ? "history · actions unavailable"
        : notification.actionsExpired ? "app closed · actions unavailable" : ""

    function actionLabel(action) {
        if (!action)
            return "";
        const supplied = String(action.text || "").trim();
        if (supplied.length > 0)
            return supplied;
        const identifier = String(action.identifier || "").trim();
        if (identifier.length === 0)
            return "";
        if (identifier.toLowerCase() === "default")
            return "Open";
        const words = identifier.replace(/[_-]+/g, " ").trim();
        return words.length > 0 ? words.charAt(0).toUpperCase() + words.slice(1) : "";
    }

    width: 304
    height: (visibleActionCount > 0 ? 120
        : String(notification.body || "").length > 55 ? 104 : 88)
        + (selected && unavailableReason.length > 0 ? 14 : 0)
    radius: Theme.radiusMedium
    color: (root.selected || cardHover.hovered) && !root.toast
        ? Theme.surfaceHover : Theme.surface
    border.width: 1
    border.color: root.selected ? Theme.accentBorder
        : critical ? Theme.danger : Theme.border

    Accessible.role: Accessible.ListItem
    Accessible.name: (root.notification.appName || "Notification") + ": "
        + (root.notification.summary || root.notification.body || "Notification")
    Accessible.description: root.unavailableReason.length > 0
        ? root.unavailableReason : root.visibleActionCount > 0
            ? root.visibleActionCount + " available actions" : ""

    Rectangle {
        id: appIcon
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.margins: Theme.spaceMd
        width: 34
        height: 34
        radius: Theme.styledRadius(12, Theme.radiusMedium)
        color: root.critical ? Theme.accentSoft : Theme.surfaceHover

        Image {
            id: notificationImage
            anchors.centerIn: parent
            width: 22
            height: 22
            source: root.notification.image || ""
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            visible: status === Image.Ready
        }

        Text {
            anchors.centerIn: parent
            visible: !notificationImage.visible
            text: String(root.notification.appName || "").length > 0
                ? root.notification.appName.charAt(0).toUpperCase() : "·"
            color: root.critical ? Theme.danger : Theme.sage
            font.family: Theme.monoFamily
            font.pixelSize: Theme.fontSize(13)
            font.weight: Theme.strongWeight
        }
    }

    Column {
        anchors.left: appIcon.right
        anchors.leftMargin: Theme.spaceMd
        anchors.right: dismissButton.left
        anchors.rightMargin: Theme.spaceSm
        anchors.top: parent.top
        anchors.topMargin: Theme.spaceMd
        spacing: 3

        Item {
            width: parent.width
            height: 15

            Text {
                anchors.left: parent.left
                anchors.right: ageText.left
                anchors.rightMargin: Theme.spaceSm
                elide: Text.ElideRight
                text: root.notification.appName || "Notification"
                textFormat: Text.PlainText
                color: Theme.textMuted
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize(10)
                font.weight: Theme.strongWeight
            }

            Text {
                id: ageText
                anchors.right: parent.right
                text: root.age
                color: Theme.textMuted
                opacity: 0.72
                font.family: Theme.monoFamily
                font.weight: Theme.bodyWeight
                font.pixelSize: Theme.fontSize(9)
            }
        }

        Text {
            width: parent.width
            elide: Text.ElideRight
            text: root.notification.summary || ""
            textFormat: Text.PlainText
            color: Theme.text
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize(12)
            font.weight: Theme.strongWeight
        }

        Text {
            width: parent.width
            maximumLineCount: 2
            elide: Text.ElideRight
            wrapMode: Text.Wrap
            textFormat: Text.PlainText
            text: root.notification.body || ""
            color: Theme.textMuted
            font.family: Theme.fontFamily
            font.weight: Theme.bodyWeight
            font.pixelSize: Theme.fontSize(10)
            lineHeight: 1.15
        }
    }

    Text {
        id: dismissButton
        anchors.right: parent.right
        anchors.rightMargin: Theme.spaceSm
        anchors.top: parent.top
        anchors.topMargin: Theme.spaceSm
        visible: !root.toast
        text: "×"
        color: dismissHover.hovered ? Theme.danger : Theme.textMuted
        font.family: Theme.monoFamily
        font.weight: Theme.bodyWeight
        font.pixelSize: Theme.fontSize(13)

        Accessible.role: Accessible.Button
        Accessible.name: "Dismiss notification"

        HoverHandler { id: dismissHover }
        TapHandler {
            onTapped: {
                root.dismissed();
            }
        }
    }

    Row {
        anchors.left: parent.left
        anchors.leftMargin: 60
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Theme.spaceSm
        spacing: Theme.spaceSm
        visible: root.visibleActionCount > 0

        Repeater {
            model: root.availableActions.slice(0, 2)

            Rectangle {
                id: actionButton
                required property var modelData
                width: Math.min(104, actionText.implicitWidth + Theme.spaceLg)
                height: 24
                radius: Theme.styledRadius(9, Theme.radiusSmall)
                color: actionHover.hovered ? Theme.surfaceHover : Theme.accentSoft

                Accessible.role: Accessible.Button
                Accessible.name: root.actionLabel(actionButton.modelData)

                Text {
                    id: actionText
                    anchors.centerIn: parent
                    text: root.actionLabel(actionButton.modelData)
                    textFormat: Text.PlainText
                    color: Theme.accent
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize(9)
                    font.weight: Theme.strongWeight
                }

                HoverHandler { id: actionHover }
                TapHandler {
                    onTapped: {
                        if (typeof actionButton.modelData.invoke === "function") {
                            actionButton.modelData.invoke();
                            root.actionInvoked();
                        }
                    }
                }
            }
        }
    }

    Text {
        anchors.left: parent.left
        anchors.leftMargin: 60
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 5
        visible: root.selected && root.unavailableReason.length > 0
        text: root.unavailableReason
        color: Theme.textMuted
        opacity: 0.72
        font.family: Theme.fontFamily
        font.weight: Theme.bodyWeight
        font.pixelSize: Theme.fontSize(8)
    }

    HoverHandler { id: cardHover }
    TapHandler { onTapped: root.highlighted() }
}
