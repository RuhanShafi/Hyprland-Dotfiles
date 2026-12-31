pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// hyprsunset and its schedule, from hyprsunset.conf.
Singleton {
    id: root
    property bool ready: false
    property bool on: false
    property var schedule: []          // { at: minutes after midnight, warm: bool }, earliest first
    readonly property string until: {
        on; // look again when it changes
        const now = new Date(), minute = now.getHours() * 60 + now.getMinutes();
        const next = [...schedule.filter(s => s.at > minute), ...schedule.filter(s => s.at <= minute)].find(s => s.warm !== on);
        return next ? Math.floor(next.at / 60) + ":" + String(next.at % 60).padStart(2, "0") : "";
    }
    function warmAt(minute) {
        const before = schedule.filter(s => s.at <= minute);
        return (before[before.length - 1] ?? schedule[schedule.length - 1])?.warm ?? false;
    }

    function toggle() {
        Quickshell.execDetached(on ? ["hyprctl", "hyprsunset", "identity"] : ["hyprctl", "hyprsunset", "temperature", String(Config.night.temperature)]);
        on = !on;
        soon.restart();
    }

    FileView {
        path: Quickshell.env("HOME") + "/.config/hypr/hyprsunset.conf"
        watchChanges: true; onFileChanged: reload(); printErrors: false
        onLoaded: {
            root.schedule = text().replace(/#.*/g, "").split("profile").slice(1).map(part => {
                const time = part.match(/time\s*=\s*(\d+):(\d+)/), heat = part.match(/temperature\s*=\s*(\d+)/);
                return time ? { at: time[1] * 60 + +time[2], warm: heat !== null && heat[1] < 6000 } : null;
            }).filter(s => s).sort((a, b) => a.at - b.at);
        }
    }
    // It does not announce changes, so ask now and then.
    Process {
        id: ask
        command: ["sh", "-c", "hyprctl hyprsunset identity get; hyprctl hyprsunset temperature"]
        stdout: StdioCollector {
            onStreamFinished: {
                // Switched off, it still reports the last temperature.
                const [off, heat] = text.trim().split(/\s+/);
                if (parseInt(heat) > 0) { root.on = off !== "true" && parseInt(heat) < 6000; root.ready = true; }
            }
        }
    }
    Timer { interval: 30000; repeat: true; running: true; triggeredOnStart: true; onTriggered: ask.running = true }
    Timer { id: soon; interval: 500; onTriggered: ask.running = true }
}
