import QtQuick

Item {
    id: root

    property string phase: "work"
    property string status: "idle"
    property int remainingSeconds: 25 * 60
    property real endsAt: 0
    property int workSeconds: 25 * 60
    property int breakSeconds: 5 * 60
    property int completedWorkSessions: 0
    property bool loaded: false
    readonly property bool busy: actionCommand.running
    property string error: ""
    readonly property bool running: status === "running"

    function applyState(value) {
        root.phase = value.phase === "break" ? "break" : "work";
        root.status = ["idle", "running", "paused"].indexOf(value.status) >= 0
            ? value.status : "idle";
        root.remainingSeconds = Math.max(0, Math.round(Number(value.remaining_seconds) || 0));
        root.endsAt = Math.max(0, Number(value.ends_at) || 0);
        root.workSeconds = Math.max(60, Math.round(Number(value.work_seconds) || 1500));
        root.breakSeconds = Math.max(60, Math.round(Number(value.break_seconds) || 300));
        root.completedWorkSessions = Math.max(0, Math.round(Number(value.completed_work_sessions) || 0));
        root.loaded = true;
        root.error = "";
    }

    function execute(arguments) {
        if (actionCommand.running)
            return;
        root.error = "";
        actionCommand.execute(arguments);
    }

    function toggle() { execute(["toggle"]); }
    function reset() { execute(["reset"]); }
    function selectPhase(requestedPhase) { execute(["select", requestedPhase]); }
    function refresh() { execute(["status"]); }

    HelperCommand {
        id: actionCommand
        helper: "cozy-pomodoro"
        failureMessage: "Could not update the focus timer."
        parseFailureMessage: "Could not read the focus timer."
        onSucceeded: function(value) { root.applyState(value); }
        onFailed: function(message) { root.error = message; }
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.running
        triggeredOnStart: true
        onTriggered: {
            const remaining = Math.max(0, Math.ceil(root.endsAt - Date.now() / 1000));
            root.remainingSeconds = remaining;
            if (remaining === 0)
                root.execute(["tick"]);
        }
    }

    Component.onCompleted: root.execute(["tick"])
}
