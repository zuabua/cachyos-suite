pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import "../theme"

PopupWindow {
    id: root

    required property Item anchorItem
    required property date currentDate
    required property var pomodoroController
    required property var agendaController
    property int shownYear: currentDate.getFullYear()
    property int shownMonth: currentDate.getMonth()
    property date selectedDate: currentDate
    property var selectedAgendaEvent: null
    readonly property string selectedDateKey: agendaController.dateKey(selectedDate)
    readonly property var agendaEvents: agendaController.loadedDate === selectedDateKey
        ? agendaController.events : []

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

    function sameDay(first, second) {
        return first.getFullYear() === second.getFullYear()
            && first.getMonth() === second.getMonth()
            && first.getDate() === second.getDate();
    }

    function selectDay(day) {
        if (day < 1)
            return;
        selectedDate = new Date(shownYear, shownMonth, day);
        selectedAgendaEvent = null;
        agendaController.loadDate(selectedDate);
    }

    function selectOffset(days) {
        const next = new Date(selectedDate.getFullYear(), selectedDate.getMonth(), selectedDate.getDate() + days);
        selectedDate = next;
        shownYear = next.getFullYear();
        shownMonth = next.getMonth();
        selectedAgendaEvent = null;
        agendaController.loadDate(selectedDate);
    }

    function changeMonth(delta) {
        const next = new Date(shownYear, shownMonth + delta, 1);
        shownYear = next.getFullYear();
        shownMonth = next.getMonth();
        selectedDate = next;
        selectedAgendaEvent = null;
        agendaController.loadDate(selectedDate);
    }

    function resetMonth() {
        shownYear = currentDate.getFullYear();
        shownMonth = currentDate.getMonth();
        selectedDate = new Date(currentDate.getFullYear(), currentDate.getMonth(), currentDate.getDate());
        selectedAgendaEvent = null;
        agendaController.loadDate(selectedDate);
    }

    function formatTimer(seconds) {
        const safe = Math.max(0, Math.floor(Number(seconds) || 0));
        const minutes = Math.floor(safe / 60);
        const remainder = safe % 60;
        return (minutes < 10 ? "0" : "") + minutes + ":" + (remainder < 10 ? "0" : "") + remainder;
    }

    anchor.item: anchorItem
    anchor.edges: Edges.Bottom
    anchor.gravity: Edges.Bottom
    anchor.margins.top: Theme.spaceXl + 6
    implicitWidth: 382
    implicitHeight: clockContent.implicitHeight + Theme.spaceLg * 2
    color: "transparent"
    grabFocus: true

    onVisibleChanged: {
        if (visible) {
            resetMonth();
            pomodoroController.refresh();
            keyboardFocus.forceActiveFocus();
        }
    }

    PopoverSurface {
        shown: root.visible
        strong: true
        anchors.fill: parent
        FocusScope {
            id: keyboardFocus
            anchors.fill: parent
            focus: true

            Keys.onPressed: function(event) {
                if (event.key === Qt.Key_Escape) {
                    root.visible = false;
                    event.accepted = true;
                } else if (event.key === Qt.Key_Left) {
                    root.selectOffset(-1);
                    event.accepted = true;
                } else if (event.key === Qt.Key_Right) {
                    root.selectOffset(1);
                    event.accepted = true;
                } else if (event.key === Qt.Key_Up) {
                    root.selectOffset(-7);
                    event.accepted = true;
                } else if (event.key === Qt.Key_Down) {
                    root.selectOffset(7);
                    event.accepted = true;
                } else if (event.key === Qt.Key_PageUp) {
                    root.changeMonth(-1);
                    event.accepted = true;
                } else if (event.key === Qt.Key_PageDown) {
                    root.changeMonth(1);
                    event.accepted = true;
                } else if (event.key === Qt.Key_Space) {
                    root.pomodoroController.toggle();
                    event.accepted = true;
                }
            }

            Column {
                id: clockContent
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
                        font.pixelSize: Theme.fontSize(17)
                        font.weight: Theme.strongWeight
                    }

                    Row {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: Theme.spaceXs

                        Rectangle {
                            width: todayLabel.implicitWidth + Theme.spaceMd * 2
                            height: 30
                            radius: Theme.styledRadius(10, Theme.radiusSmall)
                            color: todayHover.hovered ? Theme.surfaceHover : "transparent"

                            Text {
                                id: todayLabel
                                anchors.centerIn: parent
                                text: "Today"
                                color: Theme.textMuted
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSize(11)
                                font.weight: Theme.strongWeight
                            }

                            HoverHandler { id: todayHover }
                            TapHandler { onTapped: root.resetMonth() }
                        }

                        Repeater {
                            model: ["‹", "›"]

                            Rectangle {
                                id: monthButton
                                required property int index
                                required property string modelData
                                width: 30
                                height: 30
                                radius: Theme.styledRadius(10, Theme.radiusSmall)
                                color: monthHover.hovered ? Theme.surfaceHover : "transparent"

                                Text {
                                    anchors.centerIn: parent
                                    text: monthButton.modelData
                                    color: Theme.textMuted
                                    font.family: Theme.fontFamily
                                    font.weight: Theme.bodyWeight
                                    font.pixelSize: Theme.fontSize(19)
                                }

                                HoverHandler { id: monthHover }
                                TapHandler { onTapped: root.changeMonth(monthButton.index === 0 ? -1 : 1) }
                            }
                        }
                    }
                }

                Grid {
                    width: parent.width
                    columns: 7
                    columnSpacing: 5
                    rowSpacing: 4

                    Repeater {
                        model: ["M", "T", "W", "T", "F", "S", "S"]

                        Text {
                            required property string modelData
                            width: 44
                            height: 22
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            text: modelData
                            color: Theme.textMuted
                            font.family: Theme.monoFamily
                            font.pixelSize: Theme.fontSize(10)
                            font.weight: Theme.strongWeight
                        }
                    }

                    Repeater {
                        model: 42

                        Rectangle {
                            id: dayCell
                            required property int index
                            readonly property int dayNumber: root.dayForCell(index)
                            readonly property date cellDate: new Date(root.shownYear, root.shownMonth, Math.max(1, dayNumber))
                            readonly property bool today: dayNumber > 0 && root.sameDay(cellDate, root.currentDate)
                            readonly property bool selected: dayNumber > 0 && root.sameDay(cellDate, root.selectedDate)

                            width: 44
                            height: 32
                            radius: Theme.styledRadius(11, Theme.radiusSmall)
                            color: selected ? Theme.accent
                                : dayHover.hovered && dayNumber > 0 ? Theme.surfaceHover : "transparent"
                            border.width: today && !selected ? 1 : 0
                            border.color: Theme.accentBorder

                            Text {
                                anchors.centerIn: parent
                                text: dayCell.dayNumber > 0 ? dayCell.dayNumber : ""
                                color: dayCell.selected ? Theme.background : Theme.text
                                font.family: Theme.monoFamily
                                font.pixelSize: Theme.fontSize(11)
                                font.weight: dayCell.today || dayCell.selected ? Theme.strongWeight : Theme.bodyWeight
                            }

                            HoverHandler { id: dayHover }
                            TapHandler {
                                enabled: dayCell.dayNumber > 0
                                onTapped: root.selectDay(dayCell.dayNumber)
                            }
                        }
                    }
                }

                Rectangle {
                    width: parent.width
                    implicitHeight: agendaColumn.implicitHeight + Theme.spaceMd * 2
                    radius: Theme.radiusMedium
                    color: Theme.surface
                    border.width: 1
                    border.color: Theme.border

                    Column {
                        id: agendaColumn
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: Theme.spaceMd
                        spacing: Theme.spaceSm

                        Text {
                            width: parent.width
                            text: root.sameDay(root.selectedDate, root.currentDate)
                                ? "Today"
                                : Qt.formatDate(root.selectedDate, "dddd, d MMMM")
                            color: Theme.text
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize(13)
                            font.weight: Theme.strongWeight
                        }

                        Text {
                            visible: root.agendaController.loading
                            width: parent.width
                            text: "Loading agenda…"
                            color: Theme.textMuted
                            font.family: Theme.fontFamily
                            font.weight: Theme.bodyWeight
                            font.pixelSize: Theme.fontSize(11)
                        }

                        Text {
                            visible: !root.agendaController.loading && root.agendaController.error.length > 0
                            width: parent.width
                            wrapMode: Text.WordWrap
                            text: root.agendaController.error
                            color: Theme.danger
                            font.family: Theme.fontFamily
                            font.weight: Theme.bodyWeight
                            font.pixelSize: Theme.fontSize(10)
                        }

                        Column {
                            visible: !root.agendaController.loading
                                && root.agendaController.error.length === 0
                                && !root.agendaController.configured
                            width: parent.width
                            spacing: 2

                            Text {
                                width: parent.width
                                text: "No calendar source configured"
                                color: Theme.textMuted
                                font.family: Theme.fontFamily
                                font.weight: Theme.bodyWeight
                                font.pixelSize: Theme.fontSize(11)
                            }

                            Text {
                                width: parent.width
                                text: "Use cozy calendar configure <file-or-folder>"
                                color: Theme.textMuted
                                opacity: 0.65
                                font.family: Theme.monoFamily
                                font.weight: Theme.bodyWeight
                                font.pixelSize: Theme.fontSize(9)
                                elide: Text.ElideMiddle
                            }
                        }

                        Text {
                            visible: !root.agendaController.loading
                                && root.agendaController.configured
                                && root.agendaController.error.length === 0
                                && root.agendaEvents.length === 0
                            width: parent.width
                            text: "Nothing scheduled"
                            color: Theme.textMuted
                            font.family: Theme.fontFamily
                            font.weight: Theme.bodyWeight
                            font.pixelSize: Theme.fontSize(11)
                        }

                        Text {
                            visible: !root.agendaController.loading
                                && root.agendaController.sourceErrors.length > 0
                            width: parent.width
                            wrapMode: Text.WordWrap
                            maximumLineCount: 2
                            elide: Text.ElideRight
                            text: root.agendaController.sourceErrors.length > 0
                                ? root.agendaController.sourceErrors[0] : ""
                            color: Theme.warning
                            font.family: Theme.fontFamily
                            font.weight: Theme.bodyWeight
                            font.pixelSize: Theme.fontSize(9)
                        }

                        Flickable {
                            visible: !root.agendaController.loading
                                && root.agendaController.configured
                                && root.agendaController.error.length === 0
                                && root.agendaEvents.length > 0
                            width: parent.width
                            height: Math.min(184, eventList.implicitHeight)
                            contentWidth: width
                            contentHeight: eventList.implicitHeight
                            flickableDirection: Flickable.VerticalFlick
                            boundsBehavior: Flickable.StopAtBounds
                            clip: true

                            Column {
                                id: eventList
                                width: parent.width
                                spacing: 2

                                Repeater {
                                    model: root.agendaEvents

                                    Rectangle {
                                        id: eventRow
                                        required property var modelData
                                        width: eventList.width
                                        height: modelData.location ? 42 : 34
                                        radius: Theme.styledRadius(10, Theme.radiusSmall)
                                        color: eventHover.hovered || (root.selectedAgendaEvent && root.selectedAgendaEvent.id === modelData.id)
                                            ? Theme.surfaceHover : "transparent"

                                        Rectangle {
                                            anchors.left: parent.left
                                            anchors.verticalCenter: parent.verticalCenter
                                            width: 3
                                            height: parent.height - 10
                                            radius: 2
                                            color: Theme.sage
                                        }

                                        Text {
                                            anchors.left: parent.left
                                            anchors.leftMargin: Theme.spaceMd
                                            anchors.verticalCenter: parent.verticalCenter
                                            width: 54
                                            text: eventRow.modelData.time || "All day"
                                            color: Theme.textMuted
                                            font.family: Theme.monoFamily
                                            font.weight: Theme.bodyWeight
                                            font.pixelSize: Theme.fontSize(10)
                                        }

                                        Column {
                                            anchors.left: parent.left
                                            anchors.leftMargin: 76
                                            anchors.right: parent.right
                                            anchors.verticalCenter: parent.verticalCenter
                                            spacing: 1

                                            Text {
                                                width: parent.width
                                                elide: Text.ElideRight
                                                text: eventRow.modelData.title || "Untitled event"
                                                textFormat: Text.PlainText
                                                color: Theme.text
                                                font.family: Theme.fontFamily
                                                font.pixelSize: Theme.fontSize(11)
                                                font.weight: Theme.strongWeight
                                            }

                                            Text {
                                                visible: eventRow.modelData.location && eventRow.modelData.location.length > 0
                                                width: parent.width
                                                elide: Text.ElideRight
                                                text: eventRow.modelData.location || ""
                                                textFormat: Text.PlainText
                                                color: Theme.textMuted
                                                font.family: Theme.fontFamily
                                                font.weight: Theme.bodyWeight
                                                font.pixelSize: Theme.fontSize(9)
                                            }
                                        }

                                        HoverHandler { id: eventHover }
                                        TapHandler {
                                            onTapped: {
                                                if (root.selectedAgendaEvent && root.selectedAgendaEvent.id === eventRow.modelData.id)
                                                    root.selectedAgendaEvent = null;
                                                else
                                                    root.selectedAgendaEvent = eventRow.modelData;
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        Rectangle {
                            visible: root.selectedAgendaEvent !== null
                            width: parent.width
                            implicitHeight: eventDetailColumn.implicitHeight + Theme.spaceMd * 2
                            radius: Theme.styledRadius(10, Theme.radiusSmall)
                            color: Theme.surfaceHover

                            Column {
                                id: eventDetailColumn
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.margins: Theme.spaceMd
                                spacing: Theme.spaceXs

                                Text {
                                    width: parent.width
                                    text: root.selectedAgendaEvent ? root.selectedAgendaEvent.title : ""
                                    textFormat: Text.PlainText
                                    color: Theme.text
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSize(11)
                                    font.weight: Theme.strongWeight
                                    wrapMode: Text.WordWrap
                                }

                                Text {
                                    width: parent.width
                                    text: root.selectedAgendaEvent
                                        ? (root.selectedAgendaEvent.time + " · " + root.selectedAgendaEvent.calendar)
                                        : ""
                                    color: Theme.textMuted
                                    font.family: Theme.monoFamily
                                    font.weight: Theme.bodyWeight
                                    font.pixelSize: Theme.fontSize(9)
                                    elide: Text.ElideRight
                                }

                                Text {
                                    visible: root.selectedAgendaEvent
                                        && root.selectedAgendaEvent.description
                                        && root.selectedAgendaEvent.description.length > 0
                                    width: parent.width
                                    text: root.selectedAgendaEvent ? root.selectedAgendaEvent.description : ""
                                    textFormat: Text.PlainText
                                    color: Theme.textMuted
                                    font.family: Theme.fontFamily
                                    font.weight: Theme.bodyWeight
                                    font.pixelSize: Theme.fontSize(10)
                                    wrapMode: Text.WordWrap
                                    maximumLineCount: 4
                                    elide: Text.ElideRight
                                }
                            }
                        }
                    }
                }

                Rectangle {
                    width: parent.width
                    height: 144
                    radius: Theme.radiusMedium
                    color: Theme.surface
                    border.width: 1
                    border.color: root.pomodoroController.running ? Theme.accentBorder : Theme.border

                    Column {
                        anchors.fill: parent
                        anchors.margins: Theme.spaceMd
                        spacing: Theme.spaceSm

                        Row {
                            width: parent.width
                            spacing: Theme.spaceXs

                            Repeater {
                                model: [
                                    { "phase": "work", "label": "Focus" },
                                    { "phase": "break", "label": "Break" }
                                ]

                                Rectangle {
                                    required property var modelData
                                    readonly property bool active: root.pomodoroController.phase === modelData.phase
                                    width: 70
                                    height: 26
                                    radius: Theme.styledRadius(9, Theme.radiusSmall)
                                    color: active ? Theme.accentSoft : phaseHover.hovered ? Theme.surfaceHover : "transparent"
                                    border.width: active ? 1 : 0
                                    border.color: Theme.accentBorder

                                    Text {
                                        anchors.centerIn: parent
                                        text: parent.modelData.label
                                        color: parent.active ? Theme.accent : Theme.textMuted
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSize(10)
                                        font.weight: Theme.strongWeight
                                    }

                                    HoverHandler { id: phaseHover }
                                    TapHandler {
                                        enabled: !root.pomodoroController.busy
                                        onTapped: root.pomodoroController.selectPhase(parent.modelData.phase)
                                    }
                                }
                            }

                            Item {
                                width: parent.width - 140 - completedLabel.implicitWidth - Theme.spaceXs * 3
                                height: 1
                            }

                            Text {
                                id: completedLabel
                                anchors.verticalCenter: parent.verticalCenter
                                text: root.pomodoroController.completedWorkSessions + " done"
                                color: Theme.textMuted
                                font.family: Theme.monoFamily
                                font.weight: Theme.bodyWeight
                                font.pixelSize: Theme.fontSize(9)
                            }
                        }

                        Row {
                            width: parent.width
                            height: 62
                            spacing: Theme.spaceMd

                            Column {
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width - timerControls.width - Theme.spaceMd
                                spacing: 2

                                Text {
                                    text: root.formatTimer(root.pomodoroController.remainingSeconds)
                                    color: Theme.text
                                    font.family: Theme.monoFamily
                                    font.pixelSize: Theme.fontSize(29)
                                    font.weight: Theme.strongWeight
                                }

                                Text {
                                    text: root.pomodoroController.error.length > 0
                                        ? root.pomodoroController.error
                                        : root.pomodoroController.running ? "In progress"
                                        : root.pomodoroController.status === "paused" ? "Paused"
                                        : "Ready"
                                    color: root.pomodoroController.error.length > 0 ? Theme.danger : Theme.textMuted
                                    font.family: Theme.fontFamily
                                    font.weight: Theme.bodyWeight
                                    font.pixelSize: Theme.fontSize(10)
                                }
                            }

                            Row {
                                id: timerControls
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: Theme.spaceSm

                                Rectangle {
                                    width: 42
                                    height: 42
                                    radius: Theme.styledRadius(14, Theme.radiusMedium)
                                    color: timerToggleHover.hovered ? Theme.sage : Theme.accent

                                    Text {
                                        anchors.centerIn: parent
                                        text: root.pomodoroController.running ? "Ⅱ" : "▶"
                                        color: Theme.background
                                        font.family: Theme.monoFamily
                                        font.pixelSize: Theme.fontSize(14)
                                        font.weight: Theme.strongWeight
                                    }

                                    HoverHandler { id: timerToggleHover }
                                    TapHandler {
                                        enabled: !root.pomodoroController.busy
                                        onTapped: root.pomodoroController.toggle()
                                    }
                                }

                                Rectangle {
                                    width: 42
                                    height: 42
                                    radius: Theme.styledRadius(14, Theme.radiusMedium)
                                    color: timerResetHover.hovered ? Theme.surfaceHover : "transparent"
                                    border.width: 1
                                    border.color: Theme.border

                                    Text {
                                        anchors.centerIn: parent
                                        text: "↺"
                                        color: Theme.textMuted
                                        font.family: Theme.monoFamily
                                        font.weight: Theme.bodyWeight
                                        font.pixelSize: Theme.fontSize(17)
                                    }

                                    HoverHandler { id: timerResetHover }
                                    TapHandler {
                                        enabled: !root.pomodoroController.busy
                                        onTapped: root.pomodoroController.reset()
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
