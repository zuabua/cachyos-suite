import QtQuick
import Quickshell
import Quickshell.Wayland
import "../theme"

PanelWindow {
    id: root

    required property var targetScreen
    property string query: ""
    property int selectedIndex: 0
    readonly property var applications: [
        { "symbol": ">_", "title": "Kitty", "detail": "Terminal" },
        { "symbol": "F", "title": "Files", "detail": "Browse this machine" },
        { "symbol": "W", "title": "Firefox", "detail": "Browse the web" },
        { "symbol": "S", "title": "Steam", "detail": "Games library" },
        { "symbol": "·", "title": "Settings", "detail": "Shape your cozy space" }
    ]
    readonly property var filteredApplications: applications.filter(function(application) {
        const needle = root.query.toLowerCase();
        return needle.length === 0
            || application.title.toLowerCase().includes(needle)
            || application.detail.toLowerCase().includes(needle);
    })

    function open() {
        query = "";
        selectedIndex = 0;
        visible = true;
        searchInput.forceActiveFocus();
    }

    function close() {
        visible = false;
    }

    screen: targetScreen
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusiveZone: 0
    color: "#720d0b0c"
    visible: false
    WlrLayershell.namespace: "cozy-launcher"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    TapHandler { onTapped: root.close() }

    GlassSurface {
        id: drawer
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.round(parent.height * 0.19)
        width: 596
        height: Math.max(212, Math.min(466, resultsColumn.height + 158))
        radius: 28
        color: Theme.surfaceRaised
        scale: root.visible ? 1 : 0.96
        opacity: root.visible ? 1 : 0
        transformOrigin: Item.Top

        Behavior on height {
            NumberAnimation { duration: Theme.animationNormal; easing.type: Easing.OutCubic }
        }
        Behavior on scale {
            NumberAnimation { duration: Theme.animationNormal; easing.type: Easing.OutBack }
        }
        Behavior on opacity {
            NumberAnimation { duration: Theme.animationFast; easing.type: Easing.OutCubic }
        }

        TapHandler { }

        Column {
            anchors.fill: parent
            anchors.margins: Theme.spaceXl
            spacing: Theme.spaceMd

            Rectangle {
                width: parent.width
                height: 54
                radius: 18
                color: Theme.surface
                border.width: 1
                border.color: searchInput.activeFocus ? Theme.accentBorder : Theme.border

                Text {
                    id: searchMark
                    anchors.left: parent.left
                    anchors.leftMargin: Theme.spaceLg
                    anchors.verticalCenter: parent.verticalCenter
                    text: "⌕"
                    color: Theme.sage
                    font.family: Theme.monoFamily
                    font.pixelSize: 18
                }

                TextInput {
                    id: searchInput
                    anchors.left: searchMark.right
                    anchors.leftMargin: Theme.spaceMd
                    anchors.right: parent.right
                    anchors.rightMargin: Theme.spaceLg
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.query
                    color: Theme.text
                    selectionColor: Theme.accent
                    selectedTextColor: Theme.background
                    font.family: Theme.fontFamily
                    font.pixelSize: 16
                    onTextChanged: {
                        root.query = text;
                        root.selectedIndex = 0;
                    }

                    Keys.onPressed: function(event) {
                        if (event.key === Qt.Key_Escape) {
                            root.close();
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Down) {
                            root.selectedIndex = Math.min(root.filteredApplications.length - 1, root.selectedIndex + 1);
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Up) {
                            root.selectedIndex = Math.max(0, root.selectedIndex - 1);
                            event.accepted = true;
                        }
                    }
                }

                Text {
                    anchors.left: searchInput.left
                    anchors.verticalCenter: parent.verticalCenter
                    visible: searchInput.text.length === 0
                    text: "Find something…"
                    color: Theme.textMuted
                    opacity: 0.62
                    font.family: Theme.fontFamily
                    font.pixelSize: 16
                }
            }

            Row {
                spacing: Theme.spaceSm

                Repeater {
                    model: ["apps", "files", "commands", "math"]

                    Rectangle {
                        required property int index
                        required property string modelData
                        width: modeText.implicitWidth + Theme.spaceLg
                        height: 26
                        radius: 13
                        color: index === 0 ? Theme.accentSoft : "transparent"
                        border.width: 1
                        border.color: index === 0 ? Theme.accentBorder : Theme.border

                        Text {
                            id: modeText
                            anchors.centerIn: parent
                            text: modelData
                            color: index === 0 ? Theme.accent : Theme.textMuted
                            font.family: Theme.fontFamily
                            font.pixelSize: 10
                            font.weight: Font.DemiBold
                        }
                    }
                }
            }

            Column {
                id: resultsColumn
                width: parent.width
                spacing: Theme.spaceXs

                Repeater {
                    model: root.filteredApplications

                    LauncherResult {
                        required property int index
                        required property var modelData
                        symbol: modelData.symbol
                        title: modelData.title
                        detail: modelData.detail
                        selected: index === root.selectedIndex
                    }
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: root.filteredApplications.length === 0
                    text: "Nothing here yet — try another thought"
                    color: Theme.textMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                    topPadding: Theme.spaceXl
                }
            }
        }

        Text {
            anchors.right: parent.right
            anchors.rightMargin: Theme.spaceXl
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Theme.spaceMd
            text: "↑↓ move   esc close"
            color: Theme.textMuted
            opacity: 0.66
            font.family: Theme.monoFamily
            font.pixelSize: 9
        }
    }
}
