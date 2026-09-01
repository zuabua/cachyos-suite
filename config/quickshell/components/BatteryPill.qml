import QtQuick
import QtQuick.Controls
import "../theme"

Item {
    id: root

    required property var controller
    property bool shown: true
    property color barTextColor: Theme.barText
    readonly property bool available: controller.available
    readonly property int percentage: controller.percentage
    readonly property bool charging: controller.charging
    readonly property bool low: controller.low

    visible: shown && available
    implicitWidth: available ? batteryRow.implicitWidth + Theme.spaceSm * 2 : 0
    implicitHeight: 28

    Behavior on implicitWidth {
        NumberAnimation { duration: Theme.animationNormal; easing.type: Easing.OutCubic }
    }

    Rectangle {
        anchors.fill: parent
        radius: Theme.styledRadius(14, Theme.radiusSmall)
        color: hover.hovered ? Theme.surfaceHover : "transparent"
    }

    Row {
        id: batteryRow
        anchors.centerIn: parent
        spacing: 5

        Item {
            width: 19
            height: 12
            anchors.verticalCenter: parent.verticalCenter

            Rectangle {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                width: 16
                height: 10
                radius: 3
                color: "transparent"
                border.width: 1
                border.color: Theme.monochromeBar ? root.barTextColor
                    : root.low ? Theme.danger : Theme.textMuted

                Rectangle {
                    anchors.left: parent.left
                    anchors.leftMargin: 2
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.max(2, Math.round(12 * root.percentage / 100))
                    height: 6
                    radius: 2
                    color: Theme.monochromeBar ? root.barTextColor
                        : root.charging ? Theme.sage : root.low ? Theme.danger : Theme.accent
                }

                Text {
                    anchors.centerIn: parent
                    visible: root.charging
                    text: "⚡"
                    color: Theme.monochromeBar ? root.barTextColor : Theme.text
                    font.pixelSize: Theme.fontSize(7)
                }
            }

            Rectangle {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                width: 2
                height: 5
                radius: 1
                color: Theme.monochromeBar ? root.barTextColor
                    : root.low ? Theme.danger : Theme.textMuted
            }
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            height: 14
            verticalAlignment: Text.AlignVCenter
            text: root.percentage + "%"
            color: Theme.monochromeBar ? root.barTextColor
                : root.low ? Theme.danger : Theme.textMuted
            font.family: Theme.monoFamily
            font.pixelSize: Theme.barFontSize(10)
            font.weight: Theme.mediumWeight
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            height: 14
            verticalAlignment: Text.AlignVCenter
            visible: root.controller.showEstimate
                && root.controller.estimateLabel.length > 0
            text: "· " + root.controller.estimateLabel
            color: Theme.monochromeBar ? root.barTextColor
                : root.low ? Theme.danger : Theme.textMuted
            opacity: 0.82
            font.family: Theme.monoFamily
            font.weight: Theme.bodyWeight
            font.pixelSize: Theme.barFontSize(9)
        }
    }

    HoverHandler { id: hover }
    TapHandler {
        enabled: root.controller.estimateLabel.length > 0
        onTapped: root.controller.toggleEstimate()
    }
}
