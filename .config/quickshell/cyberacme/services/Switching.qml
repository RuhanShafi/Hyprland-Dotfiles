pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.config

// Switching workspace: Transition takes a still of the old one first, then this switches.
// Hyprland's keys ask for it with a custom event, and switch by themselves if nothing happens
// (see split_workspaces.lua).
Singleton {
    id: root
    property int target: 0
    property int way: 1                // 1 down the rail, -1 up
    property string screen: ""         // where a transition is running
    property bool switched: false      // the new workspace is behind the still

    function to(id) {
        const next = Hyprland.workspaces.values.find(w => w.id === id);
        const monitor = next?.monitor ?? Hyprland.focusedMonitor;
        const now = monitor?.activeWorkspace?.id ?? 0;
        target = id;
        // Hyprland hides the still for a moment when a full-screen app goes, so that only fades.
        const full = monitor?.activeWorkspace?.toplevels.values.some(t => t.lastIpcObject?.fullscreen >= 2) ?? false;
        // While one is running, go straight there: the still uncovers the latest one.
        if (!Config.motion.enabled || !Config.motion.workspaces || now === id || !monitor || full || (screen !== "" && switched)) return finish();
        way = id > now ? 1 : -1;
        if (screen === "") { switched = false; screen = monitor.name; late.restart(); }
    }
    // Straight there, with no still.
    function jump(id) { target = id; finish(); }
    function finish() {
        late.stop();
        const next = Hyprland.workspaces.values.find(w => w.id === target);
        if (next) next.activate(); else Hyprland.dispatch(`hl.dsp.focus({ workspace = '${target}' })`);
        if (screen !== "") switched = true;
    }
    function done() { screen = ""; switched = false; }
    // No still in time: switch without one.
    Timer { id: late; interval: 160; onTriggered: { root.finish(); root.done(); } }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            const match = event.name === "custom" ? event.data.match(/^cyberacme:workspace (\d+)$/) : null;
            if (!match) return;
            const id = Number(match[1]), place = id - 1 - Overview.base;
            if (Overview.open && place >= 0 && place < Workspaces.perMonitor) Overview.go(place); else root.to(id);
        }
    }
}
