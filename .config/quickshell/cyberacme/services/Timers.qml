pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Passes lock and night light times on to hypridle and hyprsunset. They only read files, so
// scripts/timers.py makes a copy of yours with the new times and starts them again with it.
Singleton {
    id: root
    readonly property string own: Quickshell.env("HOME") + "/.config/hypr/hyprsunset.conf"
    readonly property string copy: Config.folder + "/night/hypr/hyprsunset.conf"
    readonly property bool moved: Config.differing.some(p => p.startsWith("night."))
    property bool written: moved
    readonly property string nightFile: moved && written ? copy : own
    property string problem: ""

    Connections { target: Config; function onIdleTextChanged() { idle.restart(); } function onNightTextChanged() { night.restart(); } }
    // Once you have let go of the marker.
    Timer { id: idle; interval: 1200; onTriggered: { if (run.running) return restart(); const i = Config.idle; run.go("idle", [i.dim, i.lock, i.off, i.sleep]); } }
    Timer { id: night; interval: 1200; onTriggered: { if (run.running) return restart(); const n = Config.night; root.written = false; run.go("night", [n.temperature, n.from, n.to]); } }
    Process {
        id: run
        property string what: ""
        function go(name, values) {
            what = name;
            const usual = !Config.differing.some(p => p.startsWith(name + "."));
            command = [Quickshell.shellPath("scripts/timers.py"), usual ? "usual" : "set", name, Config.folder, ...values.map(String)];
            running = true;
        }
        stderr: StdioCollector { id: complaint }
        onExited: code => { root.problem = code === 0 ? "" : complaint.text.trim().split("\n").pop() || "The times could not be passed on"; if (what === "night") root.written = true; }
    }
}
