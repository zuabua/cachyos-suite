import QtQuick
import "../theme"

StatusPill {
    id: root

    required property date date
    required property var pomodoro
    required property var timers
    readonly property bool timing: pomodoro.status === "running" || pomodoro.status === "paused"
    readonly property real timerProgress: {
        const total = pomodoro.phase === "break" ? pomodoro.breakSeconds : pomodoro.workSeconds;
        return total > 0 ? Math.max(0, Math.min(1, 1 - pomodoro.remainingSeconds / total)) : 0;
    }
    signal toggled()

    implicitWidth: clockRow.implicitWidth + Theme.spaceMd * 2
    implicitHeight: 26
    accessibleName: Qt.formatDateTime(root.date, "dddd HH:mm")
    onActivated: root.toggled()

    Row {
        id: clockRow
        anchors.centerIn: parent
        spacing: Theme.spaceSm

        Text {
            text: Qt.formatDateTime(root.date, "HH:mm")
            color: root.barTextColor
            font.family: Theme.fontFamily
            font.pixelSize: Theme.barFontSize(13)
            font.weight: Theme.headingWeight
            font.features: ({ "tnum": 1 })
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Qt.formatDateTime(root.date, "ddd d MMM")
            color: root.barTextColor
            opacity: 0.66
            font.family: Theme.fontFamily
            font.pixelSize: Theme.barFontSize(12)
            font.weight: Theme.mediumWeight
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.timing
            text: Math.floor(root.pomodoro.remainingSeconds / 60) + ":"
                + String(root.pomodoro.remainingSeconds % 60).padStart(2, "0")
            color: root.pomodoro.phase === "break" ? Theme.sage : Theme.accent
            opacity: root.pomodoro.status === "paused" ? 0.5 : 1
            font.family: Theme.fontFamily
            font.pixelSize: Theme.barFontSize(12)
            font.weight: Theme.strongWeight
            font.features: ({ "tnum": 1 })
        }

        // The soonest launcher timer ("tea 4m").
        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.timers.next !== null
            text: visible ? (root.timers.next.label === "Timer" ? "" : root.timers.next.label + " ")
                + root.timers.clock(root.timers.remaining(root.timers.next)) : ""
            color: Theme.accent
            font.family: Theme.fontFamily
            font.pixelSize: Theme.barFontSize(12)
            font.weight: Theme.strongWeight
            font.features: ({ "tnum": 1 })
        }
    }

    // The focus timer draws its progress along the clock's lower edge.
    Rectangle {
        visible: root.timing
        anchors.left: parent.left
        anchors.leftMargin: Theme.spaceMd
        anchors.bottom: parent.bottom
        anchors.bottomMargin: -2
        width: (parent.width - Theme.spaceMd * 2) * root.timerProgress
        height: 2
        radius: 1
        color: root.pomodoro.phase === "break" ? Theme.sage : Theme.accent
    }
}
