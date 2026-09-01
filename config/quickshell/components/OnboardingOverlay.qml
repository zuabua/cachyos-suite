pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import "../theme"

PanelWindow {
    id: root

    required property var screenData
    required property var controller
    property int page: 0
    readonly property bool configuredPrimaryConnected: {
        for (let index = 0; index < Quickshell.screens.length; ++index) {
            if (Quickshell.screens[index].name === controller.primary)
                return true;
        }
        return false;
    }
    readonly property bool primaryScreen: configuredPrimaryConnected
        ? screenData.name === controller.primary
        : screenData === Quickshell.screens[0]

    screen: screenData
    visible: controller.loaded && !controller.completed && primaryScreen
    color: "transparent"
    aboveWindows: true
    exclusiveZone: 0
    focusable: true

    anchors { top: true; right: true; bottom: true; left: true }
    WlrLayershell.namespace: "cozy-onboarding"
    WlrLayershell.layer: WlrLayer.Overlay

    Rectangle {
        anchors.fill: parent
        color: "#b8171418"
    }

    GlassSurface {
        id: card
        anchors.centerIn: parent
        width: 570
        height: 458
        color: Theme.surfaceFrostedStrong
        radius: Theme.radiusLarge

        Column {
            anchors.fill: parent
            anchors.margins: Theme.spaceXl
            spacing: Theme.spaceMd

            Row {
                width: parent.width
                spacing: Theme.spaceSm

                Text {
                    text: "Cozy setup"
                    color: Theme.text
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize(18)
                    font.weight: Theme.strongWeight
                }

                Item { width: parent.width - 220; height: 1 }

                Text {
                    text: (root.page + 1) + " / 4"
                    color: Theme.textMuted
                    font.family: Theme.monoFamily
                    font.weight: Theme.bodyWeight
                    font.pixelSize: Theme.fontSize(10)
                }
            }

            Text {
                width: parent.width
                text: root.page === 0 ? "A calm workspace, tuned to your machine." :
                    root.page === 1 ? "Choose how your displays are arranged." :
                    root.page === 2 ? "Set the backdrop for your workspace." :
                    "Choose what happens while you are away."
                color: Theme.textMuted
                font.family: Theme.fontFamily
                font.weight: Theme.bodyWeight
                font.pixelSize: Theme.fontSize(11)
                wrapMode: Text.WordWrap
            }

            Item { width: 1; height: 2 }

            Column {
                width: parent.width
                height: 300
                spacing: Theme.spaceSm

                Column {
                    width: parent.width
                    visible: root.page === 0
                    spacing: Theme.spaceMd

                    Text {
                        width: parent.width
                        text: "Let’s make the first run useful. Cozy will discover your monitors, remember the primary display, and set safe idle behavior. You can change everything later."
                        color: Theme.text
                        font.family: Theme.fontFamily
                        font.weight: Theme.bodyWeight
                        font.pixelSize: Theme.fontSize(14)
                        lineHeight: 1.3
                        wrapMode: Text.WordWrap
                    }

                    Rectangle {
                        width: parent.width
                        height: 74
                        radius: Theme.radiusMedium
                        color: Theme.surface
                        border.width: 1
                        border.color: Theme.border

                        Text {
                            anchors.fill: parent
                            anchors.margins: Theme.spaceMd
                            text: "Display changes use a 15-second preview you explicitly keep. Everything else is saved when you press Finish."
                            color: Theme.textMuted
                            font.family: Theme.fontFamily
                            font.weight: Theme.bodyWeight
                            font.pixelSize: Theme.fontSize(11)
                            wrapMode: Text.WordWrap
                            verticalAlignment: Text.AlignVCenter
                        }
                    }
                }

                Flickable {
                    width: parent.width
                    height: parent.height
                    visible: root.page === 1
                    contentHeight: displaySetupColumn.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    ScrollIndicator.vertical: ScrollIndicator {}

                    Column {
                        id: displaySetupColumn
                        width: parent.width
                        spacing: Theme.spaceXs

                    Repeater {
                        model: root.controller.monitors

                        Rectangle {
                            required property var modelData
                            width: parent.width
                            height: 64
                            radius: Theme.radiusMedium
                            color: modelData.name === root.controller.primary
                                ? Theme.accentSoft : Theme.surface
                            border.width: 1
                            border.color: modelData.name === root.controller.primary
                                ? Theme.accentBorder : Theme.border

                            Column {
                                anchors.left: parent.left
                                anchors.leftMargin: Theme.spaceMd
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 2

                                Text {
                                    text: modelData.name
                                    color: Theme.text
                                    font.family: Theme.monoFamily
                                    font.pixelSize: Theme.fontSize(12)
                                    font.weight: Theme.strongWeight
                                }
                                Text {
                                    text: (modelData.width || 0) + " × " + (modelData.height || 0)
                                        + (modelData.focused ? " · focused" : "")
                                    color: Theme.textMuted
                                    font.family: Theme.fontFamily
                                    font.weight: Theme.bodyWeight
                                    font.pixelSize: Theme.fontSize(9)
                                }
                            }

                            Row {
                                anchors.right: parent.right
                                anchors.rightMargin: Theme.spaceSm
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: Theme.spaceXs

                                Rectangle {
                                    width: 86; height: 28
                                    radius: Theme.styledRadius(10, Theme.radiusSmall)
                                    color: modelData.name === root.controller.primary
                                        ? Theme.accent : Theme.surfaceHover
                                    Text { anchors.centerIn: parent; text: "Primary"; color: modelData.name === root.controller.primary ? Theme.background : Theme.textMuted; font.pixelSize: Theme.fontSize(10) }
                                    TapHandler {
                                        onTapped: {
                                            root.controller.primary = modelData.name;
                                            root.controller.primaryMode = "preferred";
                                            if (root.controller.secondary === modelData.name)
                                                root.controller.secondary = "";
                                        }
                                    }
                                }
                                Rectangle {
                                    width: 92; height: 28
                                    radius: Theme.styledRadius(10, Theme.radiusSmall)
                                    color: modelData.name === root.controller.secondary ? Theme.sage : Theme.surfaceHover
                                    Text { anchors.centerIn: parent; text: "Secondary"; color: modelData.name === root.controller.secondary ? Theme.background : Theme.textMuted; font.pixelSize: Theme.fontSize(10) }
                                    TapHandler {
                                        enabled: modelData.name !== root.controller.primary
                                            || root.controller.secondary === modelData.name
                                        onTapped: {
                                            root.controller.secondary = modelData.name === root.controller.secondary ? "" : modelData.name;
                                            root.controller.secondaryMode = "preferred";
                                        }
                                    }
                                }
                            }
                        }
                    }

                    Text {
                        visible: root.controller.monitors.length === 0
                        text: "No monitor information was returned yet. The focused display will be used as primary."
                        color: Theme.warning
                        font.family: Theme.fontFamily
                        font.weight: Theme.bodyWeight
                        font.pixelSize: Theme.fontSize(10)
                        wrapMode: Text.WordWrap
                    }

                    Column {
                        visible: root.controller.secondary.length > 0
                        width: parent.width
                        spacing: Theme.spaceXs
                        Text {
                            text: "Secondary position"
                            color: Theme.text
                            font.family: Theme.fontFamily
                            font.weight: Theme.strongWeight
                            font.pixelSize: Theme.fontSize(10)
                        }
                        Flow {
                            width: parent.width
                            spacing: Theme.spaceXs
                            Repeater {
                                model: ["left", "right", "above", "below"]
                                ActionButton {
                                    required property string modelData
                                    label: modelData.charAt(0).toUpperCase() + modelData.slice(1)
                                    selected: root.controller.placement === modelData
                                    available: !root.controller.displayBusy
                                    onChosen: root.controller.placement = modelData
                                }
                            }
                        }
                    }

                    Repeater {
                        model: [
                            { "label": "Primary", "name": root.controller.primary },
                            { "label": "Secondary", "name": root.controller.secondary }
                        ]

                        Column {
                            required property var modelData
                            readonly property string configuredMode: modelData.label === "Primary"
                                ? root.controller.primaryMode : root.controller.secondaryMode
                            visible: modelData.name.length > 0
                            width: parent.width
                            spacing: Theme.spaceXs

                            Text {
                                text: modelData.label + " · " + modelData.name
                                color: Theme.text
                                font.family: Theme.fontFamily
                                font.weight: Theme.strongWeight
                                font.pixelSize: Theme.fontSize(10)
                            }
                            Flow {
                                width: parent.width
                                spacing: Theme.spaceXs
                                Repeater {
                                    model: root.controller.resolutionsFor(modelData.name)
                                    ActionButton {
                                        required property string modelData
                                        label: modelData.replace("x", "×")
                                        selected: root.controller.resolutionFor(parent.parent.modelData.name,
                                            parent.parent.configuredMode) === modelData
                                        available: !root.controller.displayBusy
                                        onChosen: {
                                            const owner = parent.parent;
                                            const mode = root.controller.chooseResolution(owner.modelData.name,
                                                owner.configuredMode, modelData);
                                            if (owner.modelData.label === "Primary")
                                                root.controller.primaryMode = mode;
                                            else
                                                root.controller.secondaryMode = mode;
                                        }
                                    }
                                }
                            }
                            Flow {
                                width: parent.width
                                spacing: Theme.spaceXs
                                Repeater {
                                    model: root.controller.refreshRatesFor(modelData.name,
                                        root.controller.resolutionFor(modelData.name, configuredMode))
                                    ActionButton {
                                        required property var modelData
                                        label: Math.round(modelData.refresh * 100) / 100 + " Hz"
                                        selected: root.controller.effectiveMode(parent.parent.modelData.name,
                                            parent.parent.configuredMode) === modelData.mode
                                        available: !root.controller.displayBusy
                                        onChosen: {
                                            if (parent.parent.modelData.label === "Primary")
                                                root.controller.primaryMode = modelData.mode;
                                            else
                                                root.controller.secondaryMode = modelData.mode;
                                        }
                                    }
                                }
                            }
                            Flow {
                                width: parent.width
                                spacing: Theme.spaceXs
                                Repeater {
                                    model: [1, 1.25, 1.5, 1.75, 2]
                                    ActionButton {
                                        required property real modelData
                                        label: modelData + "× scale"
                                        selected: parent.parent.modelData.label === "Primary"
                                            ? root.controller.primaryScale === modelData
                                            : root.controller.secondaryScale === modelData
                                        available: !root.controller.displayBusy
                                        onChosen: {
                                            if (parent.parent.modelData.label === "Primary")
                                                root.controller.primaryScale = modelData;
                                            else
                                                root.controller.secondaryScale = modelData;
                                        }
                                    }
                                }
                            }
                        }
                    }

                    Flow {
                        visible: root.controller.primary.length > 0
                        width: parent.width
                        spacing: Theme.spaceXs
                        ActionButton {
                            label: root.controller.displayBusy ? "Applying…" : "Preview display setup"
                            available: !root.controller.displayBusy && root.controller.previewToken.length === 0
                            onChosen: root.controller.previewDisplay()
                        }
                        ActionButton {
                            visible: root.controller.previewToken.length > 0
                            label: "Keep (" + root.controller.previewRemaining + "s)"
                            selected: true
                            available: !root.controller.displayBusy
                            onChosen: root.controller.keepDisplay()
                        }
                        ActionButton {
                            visible: root.controller.previewToken.length > 0
                            label: "Revert"
                            available: !root.controller.displayBusy
                            onChosen: root.controller.revertDisplay()
                        }
                    }
                    }
                }

                Column {
                    width: parent.width
                    visible: root.page === 2
                    spacing: Theme.spaceMd

                    Text {
                        width: parent.width
                        text: "Cozy can start with its calm built-in backdrop, or you can choose an image from your wallpaper folder now. Automatic themes will follow the primary wallpaper when enabled later."
                        color: Theme.text
                        font.family: Theme.fontFamily
                        font.weight: Theme.bodyWeight
                        font.pixelSize: Theme.fontSize(12)
                        wrapMode: Text.WordWrap
                    }

                    Rectangle {
                        width: parent.width
                        height: 54
                        radius: Theme.radiusMedium
                        color: Theme.accentSoft
                        border.width: 1
                        border.color: Theme.accentBorder
                        Text { anchors.centerIn: parent; text: "Open wallpaper picker"; color: Theme.accent; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSize(12); font.weight: Theme.strongWeight }
                        TapHandler { onTapped: Quickshell.execDetached(["qs", "ipc", "call", "wallpaper", "toggle"]) }
                    }
                }

                Column {
                    width: parent.width
                    visible: root.page === 3
                    spacing: Theme.spaceSm

                    Repeater {
                        model: [
                            { "label": "Dim display", "key": "COZY_IDLE_DIM_SECONDS", "min": 60, "max": 1800 },
                            { "label": "Lock session", "key": "COZY_IDLE_LOCK_SECONDS", "min": 120, "max": 3600 },
                            { "label": "Power off displays", "key": "COZY_IDLE_DPMS_SECONDS", "min": 180, "max": 3600 },
                            { "label": "Suspend", "key": "COZY_IDLE_SUSPEND_SECONDS", "min": 600, "max": 7200 }
                        ]

                        Column {
                            required property var modelData
                            width: parent.width
                            spacing: 1
                            Row {
                                width: parent.width
                                Text { text: modelData.label; color: Theme.text; font.family: Theme.fontFamily; font.weight: Theme.bodyWeight; font.pixelSize: Theme.fontSize(10) }
                                Item { width: parent.width - 150; height: 1 }
                                Text { text: Math.round(root.controller.idle[modelData.key] / 60) + " min"; color: Theme.accent; font.family: Theme.monoFamily; font.weight: Theme.bodyWeight; font.pixelSize: Theme.fontSize(10) }
                            }
                            Slider {
                                width: parent.width
                                from: modelData.min
                                to: modelData.max
                                value: Number(root.controller.idle[modelData.key])
                                onMoved: root.controller.idle[modelData.key] = Math.round(value)
                            }
                        }
                    }
                }
            }

            Text {
                width: parent.width
                visible: root.controller.error.length > 0
                text: root.controller.error
                color: Theme.danger
                font.family: Theme.fontFamily
                font.weight: Theme.bodyWeight
                font.pixelSize: Theme.fontSize(9)
                wrapMode: Text.WordWrap
            }

            Row {
                width: parent.width
                spacing: Theme.spaceSm

                Rectangle {
                    width: 100; height: 34
                    radius: Theme.styledRadius(11, Theme.radiusSmall)
                    visible: root.page === 0
                    color: Theme.surfaceHover
                    Text { anchors.centerIn: parent; text: "Skip for now"; color: Theme.textMuted; font.family: Theme.fontFamily; font.weight: Theme.bodyWeight; font.pixelSize: Theme.fontSize(10) }
                    TapHandler { onTapped: root.controller.dismiss() }
                }
                Item { width: parent.width - 210; height: 1 }
                Rectangle {
                    width: 100; height: 34
                    radius: Theme.styledRadius(11, Theme.radiusSmall)
                    color: Theme.accent
                    opacity: root.controller.saving ? 0.5 : 1
                    Text { anchors.centerIn: parent; text: root.page === 3 ? "Finish" : "Continue"; color: Theme.background; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSize(11); font.weight: Theme.strongWeight }
                    TapHandler {
                        enabled: !root.controller.saving
                        onTapped: {
                            if (root.page < 3)
                                root.page += 1;
                            else
                                root.controller.save();
                        }
                    }
                }
            }
        }
    }
}
