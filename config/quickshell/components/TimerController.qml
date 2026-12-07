import QtQuick
import Quickshell

// Small countdowns started from the launcher ("tea 4m"). They survive a shell
// reload, show in the clock, and finish with a card and a chime.
Item {
    id: root

    property alias timers: kept.timers
    property real now: Date.now()
    readonly property var next: timers.length > 0 ? timers[0] : null

    signal finished(string label)

    PersistentProperties {
        id: kept
        reloadableId: "cozyTimers"
        property var timers: []
    }

    // "tea 4m", "timer 90s", "1.5h" → { label, seconds }; anything else → null.
    function parse(query) {
        const match = String(query || "").match(
            /^\s*(?:(.*?)\s+)?(\d+(?:[.,]\d+)?)\s*(s|sec|secs|seconds?|m|min|mins|minutes?|h|hr|hrs|hours?)\s*$/i);
        if (!match)
            return null;
        const unit = match[3].charAt(0).toLowerCase();
        const seconds = Math.round(Number(match[2].replace(",", "."))
            * (unit === "h" ? 3600 : unit === "m" ? 60 : 1));
        if (!(seconds >= 1 && seconds <= 86400))
            return null;
        const name = String(match[1] || "").trim();
        return { "label": name.length === 0 || /^timer$/i.test(name) ? "Timer"
            : name.charAt(0).toUpperCase() + name.slice(1, 40), "seconds": seconds };
    }

    function describe(seconds) {
        if (seconds % 3600 === 0)
            return seconds / 3600 + " hour";
        if (seconds >= 60 && seconds % 60 === 0)
            return seconds / 60 + " minute";
        return seconds < 60 ? seconds + " second" : root.clock(seconds);
    }

    function clock(seconds) {
        const hours = Math.floor(seconds / 3600);
        const minutes = Math.floor(seconds % 3600 / 60);
        const rest = String(seconds % 60).padStart(2, "0");
        return hours > 0 ? hours + ":" + String(minutes).padStart(2, "0") + ":" + rest
            : minutes + ":" + rest;
    }

    function remaining(timer) {
        return Math.max(0, Math.ceil((timer.endsAt - root.now) / 1000));
    }

    function start(label, seconds) {
        root.now = Date.now();
        root.timers = root.timers.concat([{ "id": String(Date.now()), "label": label,
            "endsAt": Date.now() + seconds * 1000 }]).sort(function(left, right) {
                return left.endsAt - right.endsAt;
            });
    }

    function cancel(id) {
        root.timers = root.timers.filter(function(timer) { return timer.id !== id; });
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.timers.length > 0
        triggeredOnStart: true
        onTriggered: {
            root.now = Date.now();
            const due = root.timers.filter(function(timer) { return timer.endsAt <= root.now; });
            if (due.length === 0)
                return;
            root.timers = root.timers.filter(function(timer) { return timer.endsAt > root.now; });
            due.forEach(function(timer) { root.finished(timer.label); });
        }
    }
}
