import QtQuick
import Quickshell
import "../theme"

PopupWindow {
    id: root

    required property Item anchorItem
    required property date currentDate

    property int shownYear: currentDate.getFullYear()
    property int shownMonth: currentDate.getMonth()

    function daysInMonth(year, month) {
        return new Date(year, month + 1, 0).getDate();
    }

    function firstMondayIndex(year, month) {
        return (new Date(year, month, 1).getDay() + 6) % 7;
    }

    function dayForCell(index) {
        const day = index - firstMondayIndex(shownYear, shownMonth) + 1;
        return day >= 1 && day <= daysInMonth(shownYear, shownMonth) ? day : 0;
    }

    function changeMonth(delta) {
        const next = new Date(shownYear, shownMonth + delta, 1);
        shownYear = next.getFullYear();
        shownMonth = next.getMonth();
    }

    function resetMonth() {
        shownYear = currentDate.getFullYear();
        shownMonth = currentDate.getMonth();
    }

    anchor.item: anchorItem
    anchor.edges: Edges.Bottom | Edges.Right
    anchor.gravity: Edges.Bottom | Edges.Left
    anchor.margins.top: Theme.spaceXl + 6
    implicitWidth: 286
    implicitHeight: 286
    color: "transparent"
    grabFocus: true

    onVisibleChanged: if (visible) resetMonth()

    GlassSurface {
        anchors.fill: parent
        color: Theme.surfaceRaised
        radius: Theme.radiusLarge
        opacity: root.visible ? 1 : 0
        scale: root.visible ? 1 : 0.96
        transformOrigin: Item.TopRight

        Behavior on opacity {
            NumberAnimation { duration: Theme.animationFast; easing.type: Easing.OutCubic }
        }
        Behavior on scale {
            NumberAnimation { duration: Theme.animationNormal; easing.type: Easing.OutBack }
        }

        Column {
            anchors.fill: parent
            anchors.margins: Theme.spaceLg
            spacing: Theme.spaceMd

            Item {
                width: parent.width
                height: 32

                Text {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: Qt.formatDate(new Date(root.shownYear, root.shownMonth, 1), "MMMM yyyy")
                    color: Theme.text
                    font.family: Theme.fontFamily
                    font.pixelSize: 16
                    font.weight: Font.DemiBold
                }

                Row {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Theme.spaceXs

                    Repeater {
                        model: ["‹", "›"]

                        Rectangle {
                            required property int index
                            required property string modelData
                            width: 30
                            height: 30
                            radius: 10
                            color: monthHover.hovered ? Theme.surfaceHover : "transparent"

                            Text {
                                anchors.centerIn: parent
                                text: modelData
                                color: Theme.textMuted
                                font.family: Theme.fontFamily
                                font.pixelSize: 19
                            }

                            HoverHandler { id: monthHover }
                            TapHandler { onTapped: root.changeMonth(index === 0 ? -1 : 1) }
                        }
                    }
                }
            }

            Grid {
                width: parent.width
                columns: 7
                columnSpacing: 4
                rowSpacing: 4

                Repeater {
                    model: ["M", "T", "W", "T", "F", "S", "S"]

                    Text {
                        required property string modelData
                        width: 32
                        height: 22
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        text: modelData
                        color: Theme.textMuted
                        font.family: Theme.monoFamily
                        font.pixelSize: 10
                        font.weight: Font.DemiBold
                    }
                }

                Repeater {
                    model: 42

                    Rectangle {
                        required property int index
                        readonly property int dayNumber: root.dayForCell(index)
                        readonly property bool today: dayNumber === root.currentDate.getDate()
                            && root.shownMonth === root.currentDate.getMonth()
                            && root.shownYear === root.currentDate.getFullYear()

                        width: 32
                        height: 27
                        radius: 10
                        color: today ? Theme.accent : "transparent"

                        Text {
                            anchors.centerIn: parent
                            text: parent.dayNumber > 0 ? parent.dayNumber : ""
                            color: parent.today ? Theme.background : Theme.text
                            font.family: Theme.monoFamily
                            font.pixelSize: 11
                            font.weight: parent.today ? Font.DemiBold : Font.Normal
                        }
                    }
                }
            }
        }
    }
}
