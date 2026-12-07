import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import "../theme"

PanelWindow {
    id: wallpaper

    required property var modelData
    required property var controller
    required property var themeController

    function fileUrl(path) {
        return "file://" + path.split("/").map(encodeURIComponent).join("/");
    }

    screen: modelData
    color: Theme.background
    exclusiveZone: 0
    exclusionMode: ExclusionMode.Ignore
    aboveWindows: false

    anchors {
        top: true
        right: true
        bottom: true
        left: true
    }

    WlrLayershell.namespace: "cozy-wallpaper"
    WlrLayershell.layer: WlrLayer.Background

    Rectangle {
        anchors.fill: parent

        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: "#181417" }
            GradientStop { position: 0.48; color: "#21191d" }
            GradientStop { position: 1.0; color: "#13171a" }
        }
    }

    readonly property string wantedSource: {
        const path = controller.selectionFor(modelData.name);
        return path.length > 0 ? fileUrl(path) : "";
    }
    // Two layers take turns: the new picture loads unseen in the idle one, then
    // dissolves over the picture that is already there.
    property bool frontIsFirst: false
    readonly property Image front: frontIsFirst ? firstLayer : secondLayer
    readonly property Image back: frontIsFirst ? secondLayer : firstLayer
    readonly property bool hasPicture: firstLayer.shown || secondLayer.shown

    onWantedSourceChanged: present()
    Component.onCompleted: present()

    function present() {
        if (wantedSource.length === 0) {
            firstLayer.leave();
            secondLayer.leave();
            return;
        }
        if (String(front.source) === wantedSource && front.status !== Image.Error)
            return;
        retire.stop();
        frontIsFirst = !frontIsFirst;
        front.fades = false;
        front.shown = false;
        front.source = wantedSource;
        if (front.status === Image.Ready)
            arrive(front);
    }

    function arrive(layer) {
        if (layer !== front)
            return;
        layer.fades = true;
        layer.shown = true;
        retire.restart();
    }

    Timer {
        id: retire
        interval: 950
        onTriggered: wallpaper.back.leave()
    }

    component Layer: Image {
        property bool shown: false
        property bool fades: false

        function leave() {
            fades = false;
            shown = false;
            source = "";
        }

        anchors.fill: parent
        z: wallpaper.front === this ? 1 : 0
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        opacity: shown ? 1 : 0
        onStatusChanged: if (status === Image.Ready) wallpaper.arrive(this)

        // Only an arriving picture animates; hiding happens underneath it.
        Behavior on opacity {
            enabled: fades
            NumberAnimation {
                duration: 900
                easing.type: Easing.InOutQuad
            }
        }
    }

    Layer { id: firstLayer }
    Layer { id: secondLayer }

    // On an empty workspace the time is etched faintly into the picture.
    readonly property var compositorMonitor: Hyprland.monitors.values.find(function(monitor) {
        return monitor.name === wallpaper.modelData.name;
    }) || null
    readonly property bool deskEmpty: compositorMonitor !== null
        && compositorMonitor.activeWorkspace !== null
        && compositorMonitor.activeWorkspace.toplevels.values.length === 0
    readonly property bool etched: themeController.options.etchedClock !== false && deskEmpty && hasPicture

    SystemClock {
        id: etchedClock
        precision: SystemClock.Minutes
        enabled: wallpaper.etched
    }

    Column {
        z: 2
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: -parent.height * 0.04
        spacing: 0
        opacity: wallpaper.etched ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 600; easing.type: Easing.InOutQuad } }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDateTime(etchedClock.date, "HH:mm")
            // Ink on a bright picture, light on a dark one.
            color: wallpaper.controller.toneFor(wallpaper.modelData.name) === "light" ? "#000000" : "#ffffff"
            opacity: 0.2
            font.family: Theme.fontFamily
            font.pixelSize: Math.round(wallpaper.height * 0.2)
            font.weight: Theme.strongWeight
            font.letterSpacing: -4
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDateTime(etchedClock.date, "dddd d MMMM").toUpperCase()
            color: wallpaper.controller.toneFor(wallpaper.modelData.name) === "light" ? "#000000" : "#ffffff"
            opacity: 0.28
            font.family: Theme.fontFamily
            font.pixelSize: Math.round(wallpaper.height * 0.016)
            font.weight: Theme.mediumWeight
            font.letterSpacing: 6
        }
    }

    // These pools belong only to the built-in backdrop. Keeping them above a
    // loaded image tints it and makes the fallback look visible through it.
    Item {
        anchors.fill: parent
        visible: !wallpaper.hasPicture

        Rectangle {
            width: Math.max(420, parent.width * 0.42)
            height: width
            radius: width / 2
            x: -width * 0.22
            y: parent.height * 0.42
            color: "#214f362d"
            rotation: -12
        }

        Rectangle {
            width: Math.max(360, parent.width * 0.34)
            height: width
            radius: width / 2
            x: parent.width * 0.7
            y: -height * 0.28
            color: "#1943553d"
        }

        Rectangle {
            width: Math.max(260, parent.width * 0.24)
            height: width
            radius: width / 2
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height * 0.56
            color: "#123f493c"
        }
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 34
        visible: !wallpaper.hasPicture
        text: "a quiet place to make things"
        color: "#597d6f69"
        font.family: Theme.fontFamily
        font.weight: Theme.bodyWeight
        font.pixelSize: Theme.fontSize(12)
        font.letterSpacing: 1.4
    }
}
