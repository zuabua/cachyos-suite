import QtQuick
import QtQuick.Controls
import "../theme"

Rectangle {
    id: root

    required property var toplevel
    property real maximumWidth: 320
    property color barTextColor: Theme.barText

    readonly property string applicationName: {
        const details = toplevel ? toplevel.lastIpcObject || ({}) : ({});
        return String(details.class || details.initialClass || "").trim();
    }
    readonly property string windowTitle: {
        const raw = toplevel ? String(toplevel.title || "") : "";
        const compact = raw.replace(/\s+/g, " ").trim();
        return compact.length > 0 ? compact : applicationName;
    }

    implicitWidth: Math.min(maximumWidth, titleText.implicitWidth + Theme.spaceLg * 2)
    implicitHeight: 28
    radius: Theme.styledRadius(14, Theme.radiusSmall)
    color: hover.hovered && !Theme.monochromeBar ? Theme.surfaceHover : "transparent"
    clip: true

    Accessible.role: Accessible.StaticText
    Accessible.name: applicationName.length > 0
        ? applicationName + " · " + windowTitle : windowTitle

    Text {
        id: titleText
        anchors.left: parent.left
        anchors.leftMargin: Theme.spaceLg
        anchors.right: parent.right
        anchors.rightMargin: Theme.spaceLg
        anchors.verticalCenter: parent.verticalCenter
        elide: Text.ElideRight
        text: root.windowTitle
        color: Theme.monochromeBar ? root.barTextColor : Theme.textMuted
        font.family: Theme.fontFamily
        font.pixelSize: Theme.barFontSize(11)
        font.weight: Theme.mediumWeight
    }

    HoverHandler { id: hover }
}
