pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.config

// Decides which on-screen display is up. One at a time; modules/osd draws it.
Singleton {
    id: root
    property string kind: ""
    property var data: ({})            // what an event was about
    property string screen: ""
    property bool open: false
    // A full-screen app covers the bars there. One that only fills the space between them does not count.
    readonly property bool full: Hyprland.monitors.values.find(m => m.name === screen)?.activeWorkspace?.toplevels.values.some(t => t.lastIpcObject?.fullscreen >= 2) ?? false
    property bool present: false       // stays true while it slides away
    property bool lowBattery: false    // comes back until plugged in or dismissed
    property var waiting: null

    // rank: 2 urgent, 1 something you did, 0 happened in the background.
    readonly property var kinds: ({
        volume:     { style: "level",  rank: 1, popout: "volume", also: "music" },
        output:     { style: "level",  rank: 0, popout: "volume" },
        microphone: { style: "level",  rank: 1, popout: "volume" },
        brightness: { style: "level",  rank: 1 },
        keyboard:   { style: "level",  rank: 1 },
        awake:      { style: "toggle", rank: 1, popout: "notifications" },
        silenced:   { style: "toggle", rank: 1, popout: "notifications" },
        night:      { style: "toggle", rank: 1 },
        power:      { style: "toggle", rank: 1, popout: "battery" },
        caps:       { style: "toggle", rank: 1 },
        charger:    { style: "event",  rank: 0, popout: "battery" },
        battery:    { style: "event",  rank: 0, popout: "battery" },
        low:        { style: "event",  rank: 2 },
        device:     { style: "event",  rank: 0, popout: "bluetooth" },
        network:    { style: "event",  rank: 0, popout: "network" },
        screenshot: { style: "event",  rank: 1 },
        preset:     { style: "event",  rank: 1 },
        opacity:    { style: "level",  rank: 1 }
    })
    readonly property string style: kinds[kind]?.style ?? ""
    readonly property bool clickable: kind === "low" || kind === "screenshot"

    function show(name, about) {
        const next = kinds[name], monitor = Hyprland.focusedMonitor;
        if (!next || !monitor) return;
        if (next.popout && (Popouts.current === next.popout || Popouts.current === next.also)) return;
        if (name === "low") lowBattery = true;
        if (next.rank === 0) {
            // Background news never interrupts a full-screen app or something you are doing.
            if (monitor.activeWorkspace?.hasFullscreen) return;
            if (open && kinds[kind].rank > 0) { waiting = { name: name, data: about, time: Date.now() }; return; }
        }
        data = about ?? {}; kind = name; open = true; present = true;
        if (screen !== monitor.name) screen = monitor.name;
        if (name === "low") timer.stop();
        else { timer.interval = next.style === "event" ? Config.osd.eventMs : Config.osd.levelMs; timer.restart(); }
    }
    function hide() {
        timer.stop(); open = false; gone.restart();
        if (lowBattery || waiting) after.restart();
    }
    function dismiss() { if (kind === "low") lowBattery = false; hide(); }
    function clearLow() { lowBattery = false; if (kind === "low") hide(); }

    Timer { id: timer; onTriggered: root.hide() }
    Timer { id: gone; interval: 320; onTriggered: root.present = root.open }
    Timer {
        id: after
        interval: 250
        onTriggered: {
            if (root.open) return;
            const next = root.waiting; root.waiting = null;
            if (root.lowBattery) root.show("low");
            else if (next && Date.now() - next.time < 10000) root.show(next.name, next.data);
        }
    }
}
