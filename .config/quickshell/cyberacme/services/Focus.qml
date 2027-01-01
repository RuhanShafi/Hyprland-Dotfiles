pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// The one timer: focus, the break after it, or any length from the calendar. The clock, the calendar, Standby and
// the lock screen all show it. It lives in a file, so that the lock screen has the same one and it survives a restart. Only the shell says when it is over.
Singleton {
    id: root
    property bool announces: false     // set by shell.qml
    property var kept: ({})            // { kind, minutes: for a timer, end: when it ends, left: ms while paused, fresh: not started yet, over }
    readonly property string kind: ["break", "timer"].includes(kept.kind) ? kept.kind : "focus"
    readonly property string title: kind === "break" ? "Break" : kind === "timer" ? "Timer" : "Focus"
    readonly property int minutes: kind === "timer" ? kept.minutes || 5 : 0
    readonly property bool running: kept.end > 0 && !over
    readonly property bool paused: !running && !over && kept.left > 0 && !kept.fresh
    readonly property bool active: running || paused       // what the clock shows
    readonly property bool changed: Object.keys(kept).length > 0
    readonly property bool over: kept.over === true || (kept.end > 0 && now >= kept.end)
    function full(kind) { return Math.max(1, Math.round((kind === "timer" ? minutes : kind === "break" ? Config.focus.rest : Config.focus.minutes) * 60)) * 1000; }
    // What it started from, which more time can add to.
    readonly property real whole: Math.max(full(kind), left)
    readonly property real left: over ? 0 : kept.end > 0 ? Math.max(0, kept.end - now) : kept.left > 0 ? kept.left : full(kind)
    readonly property string text: { const s = Math.ceil(left / 1000); return String(Math.floor(s / 60)).padStart(2, "0") + ":" + String(s % 60).padStart(2, "0"); }
    readonly property string other: kind === "timer" ? "timer" : kind === "break" ? "focus" : "break"

    property double now: Date.now()
    Timer { interval: 250; repeat: true; triggeredOnStart: true; running: (root.kept.end ?? 0) > 0; onTriggered: { root.now = Date.now(); if (root.announces && root.over) root.end(); } }
    function put(next) { now = Date.now(); kept = next; file.setText(JSON.stringify(next) + "\n"); }
    function as(kind, state) { put(Object.assign({ kind: kind }, kind === "timer" ? { minutes: minutes } : {}, state)); }
    // Any length, from the calendar.
    function start(length) { if (length > 0) put({ kind: "timer", minutes: Math.min(most, length), end: Date.now() + Math.min(most, length) * 60000 }); }
    // Starts, pauses or goes on. After the end it starts the other kind, or the same timer again.
    function toggle() {
        if (over) as(other, { end: Date.now() + full(other) });
        else if (running) as(kind, { left: left });
        else as(kind, { end: Date.now() + left });
    }
    readonly property int most: 99     // minutes, for the two big digits
    function more(minutes) {
        const next = Math.min(most * 60000, left + minutes * 60000);
        as(kind, over || running ? { end: Date.now() + next } : paused ? { left: next } : { left: next, fresh: true });
    }
    function reset() { put({}); }
    function end() {
        const at = kept.end, long = minutes === 60 ? "1 hour" : minutes + " minute";
        const words = kind === "timer" ? ["Time is up", "Your " + long + " timer has finished"] : kind === "break" ? ["Break over", "Back to it for " + Config.focus.minutes + " minutes?"] : ["Time for a break", "Take " + Config.focus.rest + " minutes."];
        // It can end while the laptop sleeps.
        if (Date.now() - at > 60000) words[1] = "It ended at " + Qt.formatTime(new Date(at), "HH:mm");
        as(kind, { over: true });
        Quickshell.execDetached(["notify-send", "-a", kind === "timer" ? "Timer" : "Focus timer"].concat(words));
    }
    FileView {
        id: file
        path: Config.folder + "/focus.json"
        watchChanges: true; printErrors: false; blockLoading: true
        onFileChanged: reload()
        onLoaded: { try { const next = JSON.parse(text()); if (next && typeof next === "object" && JSON.stringify(next) !== JSON.stringify(root.kept)) { root.now = Date.now(); root.kept = next; } } catch (error) {} }
    }
}
