import QtQuick

Item {
    id: root

    property bool configured: false
    property bool loading: false
    property var events: []
    property var sources: []
    property var sourceErrors: []
    property string loadedDate: ""
    property string requestedDate: ""
    property string pendingDate: ""
    property string error: ""

    function pad(value) {
        return value < 10 ? "0" + value : String(value);
    }

    function dateKey(value) {
        return value.getFullYear() + "-" + pad(value.getMonth() + 1) + "-" + pad(value.getDate());
    }

    function loadDate(value) {
        const key = typeof value === "string" ? value : dateKey(value);
        root.requestedDate = key;
        if (agendaCommand.running) {
            root.pendingDate = key;
            return;
        }
        root.loading = true;
        root.error = "";
        agendaCommand.execute(["events", key]);
    }

    function applyResult(value) {
        root.configured = value.configured === true;
        root.events = value.events || [];
        root.sources = value.sources || [];
        root.sourceErrors = value.errors || [];
        root.loadedDate = value.date || root.requestedDate;
        root.error = "";
    }

    HelperCommand {
        id: agendaCommand
        helper: "cozy-calendar"
        failureMessage: "Could not load the agenda."
        parseFailureMessage: "Could not read calendar data."
        onSucceeded: function(value) { root.applyResult(value); }
        onFailed: function(message) { root.error = message; }
        onCompleted: function(exitCode) {
            root.loading = false;
            if (root.pendingDate.length > 0 && root.pendingDate !== root.loadedDate) {
                const nextDate = root.pendingDate;
                root.pendingDate = "";
                Qt.callLater(function() { root.loadDate(nextDate); });
            } else {
                root.pendingDate = "";
            }
        }
    }
}
