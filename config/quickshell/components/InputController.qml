import QtQuick

Item {
    id: root
    property string layout: "dk"
    property real sensitivity: 0
    property bool mouseAcceleration: true
    property bool naturalScroll: true
    property bool tapToClick: true
    property var devices: ({ "keyboards": [], "mice": [], "touch": [] })
    readonly property bool busy: saveCommand.running
    property string error: ""

    function read(value) {
        root.layout = value.layout || "dk"; root.sensitivity = Number(value.sensitivity || 0);
        root.mouseAcceleration = value.acceleration !== false;
        root.naturalScroll = value.natural_scroll !== false; root.tapToClick = value.tap_to_click !== false;
        root.devices = value.devices || root.devices; root.error = "";
    }
    function refresh() { statusCommand.execute(["status"]); }
    function save() {
        if (saveCommand.running) return;
        root.error = "";
        saveCommand.execute(["save", "--layout", root.layout,
            "--sensitivity", String(root.sensitivity),
            root.mouseAcceleration ? "--acceleration" : "--no-acceleration",
            root.naturalScroll ? "--natural-scroll" : "--no-natural-scroll",
            root.tapToClick ? "--tap-to-click" : "--no-tap-to-click"]);
    }
    HelperCommand {
        id: statusCommand
        helper: "cozy-input"
        failureMessage: "Input settings are unavailable."
        parseFailureMessage: failureMessage
        onSucceeded: function(value) { root.read(value); }
        onFailed: function(message) { root.error = message; }
    }
    HelperCommand {
        id: saveCommand
        helper: "cozy-input"
        failureMessage: "Could not save input settings."
        parseFailureMessage: "Input settings were saved, but the response was unreadable."
        onSucceeded: function(value) { root.read(value); }
        onFailed: function(message) { root.error = message; }
    }
    Component.onCompleted: root.refresh()
}
