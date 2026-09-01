import QtQuick
import "../theme"

Rectangle {
    id: root

    required property var controller
    property color barTextColor: Theme.barText
    signal toggled()

    readonly property var player: controller.currentPlayer
    readonly property string title: player && String(player.trackTitle || "").trim().length > 0
        ? player.trackTitle : player ? player.identity : "Media"

    implicitWidth: Math.min(252, content.implicitWidth + Theme.spaceMd * 2)
    implicitHeight: 28
    radius: Theme.styledRadius(14, Theme.radiusSmall)
    color: hover.hovered ? Theme.surfaceHover : "transparent"
    clip: true

    Row {
        id: content
        anchors.left: parent.left
        anchors.leftMargin: Theme.spaceSm
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.spaceSm

        Rectangle {
            width: 21
            height: 21
            radius: Theme.styledRadius(8, Theme.radiusSmall)
            color: Theme.monochromeBar ? "transparent" : playHover.hovered ? Theme.accentSoft : Theme.surface
            border.width: Theme.monochromeBar ? 0 : 1
            border.color: Theme.border

            Text {
                anchors.centerIn: parent
                text: root.player && root.player.isPlaying ? "Ⅱ" : "▶"
                color: Theme.monochromeBar ? root.barTextColor : Theme.accent
                font.family: Theme.monoFamily
                font.pixelSize: Theme.fontSize(root.player && root.player.isPlaying ? 9 : 8)
                font.weight: Theme.headingWeight
            }

            HoverHandler { id: playHover }
            TapHandler { onTapped: root.controller.togglePlaying() }
        }

        Text {
            width: Math.min(188, implicitWidth)
            height: parent.height
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
            text: root.title
            color: Theme.monochromeBar ? root.barTextColor : Theme.text
            font.family: Theme.fontFamily
            font.pixelSize: Theme.barFontSize(11)
            font.weight: Theme.mediumWeight

            TapHandler { onTapped: root.toggled() }
        }
    }

    HoverHandler { id: hover }
    WheelHandler {
        onWheel: function(event) {
            if (event.angleDelta.y > 0)
                root.controller.previous();
            else if (event.angleDelta.y < 0)
                root.controller.next();
            event.accepted = true;
        }
    }
}
