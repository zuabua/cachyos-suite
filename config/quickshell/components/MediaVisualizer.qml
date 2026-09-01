pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Services.Pipewire
import "../theme"

Item {
    id: root

    property bool active: false
    readonly property int barCount: 22
    readonly property int barSpacing: 3
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property real outputLevel: root.active ? Math.max(0, Math.min(1, peakMonitor.peak)) : 0
    implicitHeight: 38

    PwNodePeakMonitor {
        id: peakMonitor
        node: root.sink
        enabled: root.active && root.sink !== null
    }

    Row {
        anchors.fill: parent
        spacing: root.barSpacing

        Repeater {
            model: root.barCount

            Item {
                id: barItem
                required property int index
                width: (root.width - root.barSpacing * (root.barCount - 1)) / root.barCount
                height: root.height

                Rectangle {
                    anchors.bottom: parent.bottom
                    width: parent.width
                    readonly property real shape: 0.48
                        + 0.34 * Math.abs(Math.sin(barItem.index * 0.72))
                        + 0.18 * Math.abs(Math.cos(barItem.index * 0.31))
                    readonly property real channelLevel: peakMonitor.peaks.length > 0
                        ? Number(peakMonitor.peaks[barItem.index % peakMonitor.peaks.length])
                        : root.outputLevel
                    height: Math.min(root.height, 4 + channelLevel * (root.height - 4) * shape)
                    radius: width / 2
                    color: barItem.index % 5 === 0 ? Theme.accent
                        : barItem.index % 3 === 0 ? Theme.cyan : Theme.sage
                    opacity: root.active ? 0.4 + root.outputLevel * 0.5 : 0.24

                    Behavior on height {
                        NumberAnimation { duration: 65; easing.type: Easing.OutCubic }
                    }
                    Behavior on opacity {
                        NumberAnimation { duration: Theme.animationNormal }
                    }
                }
            }
        }
    }
}
