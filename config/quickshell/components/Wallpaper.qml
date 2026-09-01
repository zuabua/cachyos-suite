import QtQuick
import Quickshell
import Quickshell.Wayland
import "../theme"

PanelWindow {
    id: wallpaper

    required property var modelData
    required property var controller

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

    Image {
        id: selectedWallpaper
        anchors.fill: parent
        source: wallpaper.controller.selectionFor(wallpaper.modelData.name).length > 0
            ? wallpaper.fileUrl(wallpaper.controller.selectionFor(wallpaper.modelData.name)) : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        opacity: status === Image.Ready ? 1 : 0

        Behavior on opacity { NumberAnimation { duration: Theme.animationNormal } }
    }

    // These pools belong only to the built-in backdrop. Keeping them above a
    // loaded image tints it and makes the fallback look visible through it.
    Item {
        anchors.fill: parent
        visible: selectedWallpaper.status !== Image.Ready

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
        visible: selectedWallpaper.opacity === 0
        text: "a quiet place to make things"
        color: "#597d6f69"
        font.family: Theme.fontFamily
        font.weight: Theme.bodyWeight
        font.pixelSize: Theme.fontSize(12)
        font.letterSpacing: 1.4
    }
}
