import QtQuick
import QtQuick.Controls
import Quickshell
import "../theme"

PopupWindow {
    id: root

    required property Item anchorItem

    property bool wifiEnabled: true
    property bool bluetoothEnabled: true
    property bool focusEnabled: false
    property bool gameEnabled: false

    anchor.item: anchorItem
    anchor.edges: Edges.Bottom | Edges.Right
    anchor.gravity: Edges.Bottom | Edges.Left
    anchor.margins.top: Theme.spaceXl + 6
    implicitWidth: 306
    implicitHeight: 286
    color: "transparent"
    grabFocus: true

    GlassSurface {
        anchors.fill: parent
        color: Theme.surfaceRaised
        radius: Theme.radiusLarge
        opacity: root.visible ? 1 : 0
        scale: root.visible ? 1 : 0.96
        transformOrigin: Item.TopRight

        Behavior on opacity {
            NumberAnimation { duration: Theme.animationFast; easing.type: Easing.OutCubic }
        }
        Behavior on scale {
            NumberAnimation { duration: Theme.animationNormal; easing.type: Easing.OutBack }
        }

        Column {
            anchors.fill: parent
            anchors.margins: Theme.spaceLg
            spacing: Theme.spaceMd

            Text {
                text: "Quick settings"
                color: Theme.text
                font.family: Theme.fontFamily
                font.pixelSize: 16
                font.weight: Font.DemiBold
            }

            Grid {
                columns: 2
                columnSpacing: Theme.spaceSm
                rowSpacing: Theme.spaceSm

                QuickSettingTile {
                    symbol: "Wi"
                    title: "Wi-Fi"
                    detail: root.wifiEnabled ? "Connected" : "Off"
                    active: root.wifiEnabled
                    onToggled: root.wifiEnabled = !root.wifiEnabled
                }

                QuickSettingTile {
                    symbol: "Bt"
                    title: "Bluetooth"
                    detail: root.bluetoothEnabled ? "On" : "Off"
                    active: root.bluetoothEnabled
                    onToggled: root.bluetoothEnabled = !root.bluetoothEnabled
                }

                QuickSettingTile {
                    symbol: "F"
                    title: "Focus"
                    detail: root.focusEnabled ? "Quiet" : "Off"
                    active: root.focusEnabled
                    onToggled: root.focusEnabled = !root.focusEnabled
                }

                QuickSettingTile {
                    symbol: "G"
                    title: "Gaming"
                    detail: root.gameEnabled ? "Ready" : "Off"
                    active: root.gameEnabled
                    onToggled: root.gameEnabled = !root.gameEnabled
                }
            }

            Row {
                width: parent.width
                spacing: Theme.spaceMd

                Text {
                    width: 18
                    height: 24
                    verticalAlignment: Text.AlignVCenter
                    text: "☼"
                    color: Theme.accent
                    font.pixelSize: 15
                }

                Slider {
                    id: brightnessSlider
                    width: parent.width - 30
                    height: 24
                    from: 0
                    to: 1
                    value: 0.72

                    background: Rectangle {
                        x: brightnessSlider.leftPadding
                        y: brightnessSlider.topPadding + brightnessSlider.availableHeight / 2 - height / 2
                        width: brightnessSlider.availableWidth
                        height: 5
                        radius: 3
                        color: Theme.surfaceHover

                        Rectangle {
                            width: brightnessSlider.visualPosition * parent.width
                            height: parent.height
                            radius: parent.radius
                            color: Theme.accent
                        }
                    }

                    handle: Rectangle {
                        x: brightnessSlider.leftPadding + brightnessSlider.visualPosition * (brightnessSlider.availableWidth - width)
                        y: brightnessSlider.topPadding + brightnessSlider.availableHeight / 2 - height / 2
                        width: 14
                        height: 14
                        radius: 7
                        color: Theme.text
                        border.width: 3
                        border.color: Theme.accent
                    }
                }
            }

            Rectangle {
                width: parent.width
                height: 1
                color: Theme.border
            }

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: Theme.spaceSm

                Repeater {
                    model: ["lock", "logout", "power"]

                    Rectangle {
                        required property string modelData
                        width: 78
                        height: 30
                        radius: 11
                        color: actionHover.hovered ? Theme.surfaceHover : "transparent"

                        Text {
                            anchors.centerIn: parent
                            text: modelData
                            color: modelData === "power" ? Theme.danger : Theme.textMuted
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                            font.weight: Font.Medium
                        }

                        HoverHandler { id: actionHover }
                    }
                }
            }
        }
    }
}
