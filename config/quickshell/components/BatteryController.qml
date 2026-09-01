import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower

Item {
    id: root

    readonly property var battery: UPower.displayDevice
    readonly property bool available: battery !== null
        && battery.ready
        && battery.isPresent
        && battery.isLaptopBattery
    readonly property int percentage: available ? Math.round(battery.percentage * 100) : 0
    readonly property bool charging: available
        && (battery.state === UPowerDeviceState.Charging
            || battery.state === UPowerDeviceState.PendingCharge)
    readonly property bool full: available && battery.state === UPowerDeviceState.FullyCharged
    readonly property int estimateSeconds: !available ? 0
        : charging ? Math.round(battery.timeToFull)
        : Math.round(battery.timeToEmpty)
    readonly property bool low: available && percentage <= 15 && !charging
    readonly property bool critical: available && percentage <= 7 && !charging
    readonly property string estimateLabel: formatDuration(estimateSeconds)
    property bool showEstimate: false
    readonly property string helperRoot: {
        const projectRoot = Quickshell.env("COZY_PROJECT_ROOT") || "";
        return projectRoot.length > 0
            ? projectRoot + "/bin"
            : Quickshell.env("HOME") + "/.local/bin";
    }
    readonly property string helperPath: helperRoot + "/cozy-battery"

    function formatDuration(seconds) {
        if (seconds <= 0)
            return "";
        const minutes = Math.max(1, Math.round(seconds / 60));
        const hours = Math.floor(minutes / 60);
        const remainder = minutes % 60;
        if (hours > 0 && remainder > 0)
            return hours + "h " + remainder + "m";
        if (hours > 0)
            return hours + "h";
        return remainder + "m";
    }

    function toggleEstimate() {
        root.showEstimate = !root.showEstimate;
    }

    function check() {
        if (!root.available || checkProcess.running)
            return;
        checkProcess.exec([
            root.helperPath, "check", String(root.percentage),
            root.full ? "full" : root.charging ? "charging" : "discharging",
            String(root.estimateSeconds)
        ]);
    }

    Process { id: checkProcess }

    Timer {
        interval: 30000
        repeat: true
        running: root.available
        triggeredOnStart: true
        onTriggered: root.check()
    }
}
