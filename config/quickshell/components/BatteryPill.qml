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
    implicitHeight: 26

    Behavior on implicitWidth {
        NumberAnimation { duration: Theme.animationNormal; easing.type: Easing.OutCubic }
    }

    Rectangle {
        anchors.fill: parent
        radius: Theme.radiusSmall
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
                border.color: root.barTextColor

                Rectangle {
                    anchors.left: parent.left
                    anchors.leftMargin: 2
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.max(2, Math.round(12 * root.percentage / 100))
                    height: 6
                    radius: 2
                    color: root.low && !root.charging ? Theme.danger : root.barTextColor
                }

                Text {
                    anchors.centerIn: parent
                    visible: root.charging
                    text: "⚡"
                    color: root.barTextColor
                    font.pixelSize: Theme.fontSize(7)
                }
            }

            Rectangle {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                width: 2
                height: 5
                radius: 1
                color: root.barTextColor
            }
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            height: 14
            verticalAlignment: Text.AlignVCenter
            text: root.percentage + "%"
            color: root.barTextColor
            font.family: Theme.fontFamily
            font.pixelSize: Theme.barFontSize(11)
            font.weight: Theme.mediumWeight
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            height: 14
            verticalAlignment: Text.AlignVCenter
            visible: root.controller.showEstimate
                && root.controller.estimateLabel.length > 0
            text: "· " + root.controller.estimateLabel
            color: root.barTextColor
            opacity: 0.82
            font.family: Theme.fontFamily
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
