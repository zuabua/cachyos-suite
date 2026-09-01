import QtQuick
import QtQuick.Controls
import "../theme"

Rectangle {
    id: root

    required property var stream
    readonly property string streamName: stream.properties["application.name"]
        || (stream.description.length > 0 ? stream.description : stream.name)
    readonly property string mediaName: String(stream.properties["media.name"] || "")
    readonly property string processName: String(stream.properties["application.process.binary"] || "")
    readonly property string streamDetail: mediaName.length > 0 && mediaName !== streamName
        ? mediaName : processName.length > 0 && processName !== streamName ? processName : "Application audio"
    readonly property bool available: stream !== null && stream.audio !== null

    width: 100
    height: 52
    radius: Theme.styledRadius(11, Theme.radiusSmall)
    color: hover.hovered ? Theme.surfaceHover : "transparent"

    Text {
        anchors.left: parent.left
        anchors.leftMargin: Theme.spaceSm
        anchors.right: volumeText.left
        anchors.rightMargin: Theme.spaceSm
        anchors.top: parent.top
        anchors.topMargin: 6
        elide: Text.ElideRight
        text: root.streamName
        color: Theme.text
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize(10)
        font.weight: Theme.strongWeight
    }

    Text {
        anchors.left: parent.left
        anchors.leftMargin: Theme.spaceSm
        anchors.right: volumeText.left
        anchors.rightMargin: Theme.spaceSm
        anchors.top: parent.top
        anchors.topMargin: 21
        elide: Text.ElideRight
        text: root.streamDetail
        color: Theme.textMuted
        font.family: Theme.fontFamily
        font.weight: Theme.bodyWeight
        font.pixelSize: Theme.fontSize(8)
    }

    Slider {
        id: streamSlider
        anchors.left: parent.left
        anchors.leftMargin: Theme.spaceSm
        anchors.right: volumeText.left
        anchors.rightMargin: Theme.spaceSm
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 2
        height: 15
        from: 0
        to: 1.5
        value: root.available ? root.stream.audio.volume : 0
        enabled: root.available
        onMoved: root.stream.audio.volume = value

        background: Rectangle {
            x: streamSlider.leftPadding
            y: streamSlider.topPadding + streamSlider.availableHeight / 2 - height / 2
            width: streamSlider.availableWidth
            height: 4
            radius: 2
            color: Theme.surfaceHover

            Rectangle {
                width: streamSlider.visualPosition * parent.width
                height: parent.height
                radius: parent.radius
                color: Theme.accent
            }
        }

        handle: Rectangle {
            x: streamSlider.leftPadding + streamSlider.visualPosition * (streamSlider.availableWidth - width)
            y: streamSlider.topPadding + streamSlider.availableHeight / 2 - height / 2
            width: 10
            height: 10
            radius: 5
            color: Theme.text
            border.width: 2
            border.color: Theme.accent
        }
    }

    Text {
        id: volumeText
        anchors.right: parent.right
        anchors.rightMargin: Theme.spaceSm
        anchors.top: parent.top
        anchors.topMargin: 7
        text: root.available && root.stream.audio.muted ? "muted"
            : root.available ? Math.round(root.stream.audio.volume * 100) + "%" : "--"
        color: root.available && root.stream.audio.muted ? Theme.danger : Theme.textMuted
        font.family: Theme.monoFamily
        font.weight: Theme.bodyWeight
        font.pixelSize: Theme.fontSize(9)

        TapHandler {
            enabled: root.available
            onTapped: root.stream.audio.muted = !root.stream.audio.muted
        }
    }

    HoverHandler { id: hover }
}
