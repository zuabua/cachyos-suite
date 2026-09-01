import QtQuick
import QtQuick.Controls
import "../theme"

Rectangle {
    id: root

    required property var monitor
    property bool busy: false
    property real previewBrightness: Number(monitor.brightness || 0)
    property bool dirty: false

    signal setRequested(string bus, string fingerprint, real brightness)

    onMonitorChanged: {
        if (!slider.pressed) {
            root.previewBrightness = Number(monitor.brightness || 0);
            root.dirty = false;
        }
    }

    height: monitor.controllable ? 72 : 58
    radius: Theme.styledRadius(12, Theme.radiusMedium)
    color: Theme.surface
    border.width: 1
    border.color: root.busy ? Theme.accentBorder : Theme.border

    Text {
        anchors.left: parent.left
        anchors.leftMargin: Theme.spaceMd
        anchors.right: percent.left
        anchors.rightMargin: Theme.spaceSm
        anchors.top: parent.top
        anchors.topMargin: 9
        text: String(root.monitor.name || "External monitor")
        elide: Text.ElideRight
        color: Theme.text
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize(10)
        font.weight: Theme.strongWeight
    }

    Text {
        id: percent
        anchors.right: parent.right
        anchors.rightMargin: Theme.spaceMd
        anchors.top: parent.top
        anchors.topMargin: 9
        text: root.busy ? "…" : root.monitor.controllable
            ? Math.round(root.previewBrightness * 100) + "%" : "unavailable"
        color: root.monitor.controllable ? Theme.textMuted : Theme.danger
        font.family: Theme.monoFamily
        font.weight: Theme.bodyWeight
        font.pixelSize: Theme.fontSize(8)
    }

    Text {
        anchors.left: parent.left
        anchors.leftMargin: Theme.spaceMd
        anchors.right: parent.right
        anchors.rightMargin: Theme.spaceMd
        anchors.top: parent.top
        anchors.topMargin: 25
        visible: !root.monitor.controllable
        text: String(root.monitor.error || "This monitor does not expose DDC/CI brightness.")
        elide: Text.ElideRight
        color: Theme.textMuted
        font.family: Theme.fontFamily
        font.weight: Theme.bodyWeight
        font.pixelSize: Theme.fontSize(8)
    }

    Slider {
        id: slider
        anchors.left: parent.left
        anchors.leftMargin: Theme.spaceMd
        anchors.right: parent.right
        anchors.rightMargin: Theme.spaceMd
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 7
        height: 27
        visible: root.monitor.controllable
        enabled: root.monitor.controllable && !root.busy
        from: 0.01
        to: 1
        value: root.previewBrightness
        onMoved: {
            root.previewBrightness = value;
            root.dirty = true;
            if (!pressed)
                keyboardCommit.restart();
        }
        onPressedChanged: {
            if (!pressed && root.dirty) {
                keyboardCommit.stop();
                root.dirty = false;
                root.setRequested(String(root.monitor.bus || ""),
                    String(root.monitor.fingerprint || ""), root.previewBrightness);
            }
        }

        background: Rectangle {
            x: slider.leftPadding
            y: slider.topPadding + slider.availableHeight / 2 - height / 2
            width: slider.availableWidth
            height: 5
            radius: 3
            color: Theme.surfaceHover
            Rectangle {
                width: slider.visualPosition * parent.width
                height: parent.height
                radius: parent.radius
                color: Theme.accent
            }
        }
        handle: Rectangle {
            x: slider.leftPadding + slider.visualPosition * (slider.availableWidth - width)
            y: slider.topPadding + slider.availableHeight / 2 - height / 2
            width: 13
            height: 13
            radius: 7
            color: Theme.text
            border.width: 3
            border.color: Theme.accent
        }
    }

    Timer {
        id: keyboardCommit
        interval: 350
        onTriggered: {
            if (root.dirty && !slider.pressed) {
                root.dirty = false;
                root.setRequested(String(root.monitor.bus || ""),
                    String(root.monitor.fingerprint || ""), root.previewBrightness);
            }
        }
    }
}
