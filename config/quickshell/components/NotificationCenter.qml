import QtQuick
import Quickshell
import "../theme"

PopupWindow {
    id: root

    required property Item anchorItem
    property bool quiet: false
    property bool cleared: false
    signal previewRequested()

    anchor.item: anchorItem
    anchor.edges: Edges.Bottom | Edges.Right
    anchor.gravity: Edges.Bottom | Edges.Left
    anchor.margins.top: Theme.spaceXl + 6
    implicitWidth: 340
    implicitHeight: 354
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

            Item {
                width: parent.width
                height: 32

                Text {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Notifications"
                    color: Theme.text
                    font.family: Theme.fontFamily
                    font.pixelSize: 16
                    font.weight: Font.DemiBold
                }

                Rectangle {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    width: quietLabel.implicitWidth + Theme.spaceLg
                    height: 28
                    radius: 14
                    color: root.quiet ? Theme.accentSoft : Theme.surface
                    border.width: 1
                    border.color: root.quiet ? Theme.accentBorder : Theme.border

                    Text {
                        id: quietLabel
                        anchors.centerIn: parent
                        text: root.quiet ? "quiet on" : "quiet"
                        color: root.quiet ? Theme.accent : Theme.textMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: 10
                        font.weight: Font.DemiBold
                    }

                    TapHandler { onTapped: root.quiet = !root.quiet }
                }
            }

            Item {
                width: parent.width
                height: 20

                Text {
                    anchors.left: parent.left
                    text: root.cleared ? "all quiet" : "Now"
                    color: Theme.textMuted
                    font.family: Theme.monoFamily
                    font.pixelSize: 10
                    font.weight: Font.DemiBold
                }

                Row {
                    anchors.right: parent.right
                    spacing: Theme.spaceMd

                    Text {
                        text: "preview"
                        color: previewHover.hovered ? Theme.text : Theme.textMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: 10
                        HoverHandler { id: previewHover }
                        TapHandler { onTapped: root.previewRequested() }
                    }

                    Text {
                        text: root.cleared ? "restore" : "clear"
                        color: clearHover.hovered ? Theme.text : Theme.textMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: 10
                        HoverHandler { id: clearHover }
                        TapHandler { onTapped: root.cleared = !root.cleared }
                    }
                }
            }

            Column {
                width: parent.width
                spacing: Theme.spaceSm
                visible: !root.cleared

                NotificationCard {
                    appName: "Music"
                    age: "now"
                    title: "Still with you"
                    body: "The quiet playlist has moved to something warmer."
                    symbol: "♪"
                    warm: true
                }

                NotificationCard {
                    appName: "System"
                    age: "8m"
                    title: "A gentle reminder"
                    body: "Updates are ready whenever you have a moment."
                    symbol: "·"
                }
            }

            Item {
                width: parent.width
                height: 170
                visible: root.cleared

                Column {
                    anchors.centerIn: parent
                    spacing: Theme.spaceSm

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "○"
                        color: Theme.sage
                        font.family: Theme.monoFamily
                        font.pixelSize: 24
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "Nothing asking for you"
                        color: Theme.textMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                    }
                }
            }
        }
    }
}
