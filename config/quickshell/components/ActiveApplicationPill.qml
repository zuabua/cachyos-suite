import QtQuick
import Quickshell
import Quickshell.Widgets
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

    implicitWidth: Math.min(maximumWidth, titleText.implicitWidth + Theme.spaceMd * 2 + (appIcon.visible ? 24 : 0))
    implicitHeight: 26
    color: "transparent"
    clip: true

    Accessible.role: Accessible.StaticText
    Accessible.name: applicationName.length > 0
        ? applicationName + " · " + windowTitle : windowTitle

    IconImage {
        id: appIcon
        anchors.left: parent.left
        anchors.leftMargin: Theme.spaceMd
        anchors.verticalCenter: parent.verticalCenter
        implicitSize: 16
        source: {
            const entry = root.applicationName.length > 0
                ? DesktopEntries.heuristicLookup(root.applicationName) : null;
            return Quickshell.iconPath(entry && entry.icon ? entry.icon : root.applicationName, true);
        }
        visible: status === Image.Ready
    }

    Text {
        id: titleText
        anchors.left: parent.left
        anchors.leftMargin: Theme.spaceMd + (appIcon.visible ? 24 : 0)
        anchors.right: parent.right
        anchors.rightMargin: Theme.spaceMd
        anchors.verticalCenter: parent.verticalCenter
        elide: Text.ElideRight
        text: root.windowTitle
        color: root.barTextColor
        font.family: Theme.fontFamily
        font.pixelSize: Theme.barFontSize(11)
        font.weight: Theme.mediumWeight
    }

}
