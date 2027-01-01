pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland

// The workspace overview: whether it is open, what is chosen, and moving windows about.
// Always ten places, 0 to 9, whichever screen it is on.
Singleton {
    id: root
    property bool open: false
    property bool present: false       // stays true until it has gone back to a workspace
    property string screen: ""
    property int chosen: 0
    property int picked: -1            // window within the chosen one, or -1
    property string find: ""

    readonly property var monitor: Hyprland.monitors.values.find(m => m.name === screen) ?? null
    property int base: 0               // 10 on a second screen, where 1 is workspace 11
    readonly property int current: (monitor?.activeWorkspace?.id ?? 1) - 1 - base
    readonly property var places: Array.from({ length: Workspaces.perMonitor }, (_, i) => Hyprland.workspaces.values.find(w => w.id === base + i + 1) ?? null)
    // The windows in each place, left to right.
    readonly property var windows: places.map(w => (w?.toplevels.values ?? []).slice().sort((a, b) => {
        const p = a.lastIpcObject?.at ?? [0, 0], q = b.lastIpcObject?.at ?? [0, 0];
        return p[0] - q[0] || p[1] - q[1];
    }))
    readonly property int count: windows.reduce((sum, list) => sum + list.length, 0)
    function app(window) { return window?.lastIpcObject?.class || window?.wayland?.appId || ""; }

    function show() {
        const here = Popouts.focused();
        if (present || here === "" || Session.open) return;
        Popouts.close(); Shortcuts.close(); Clipboard.close(); Launcher.close(); Settings.close(); Hyprland.refreshToplevels();
        screen = here;
        base = Math.floor(((monitor?.activeWorkspace?.id ?? 1) - 1) / Workspaces.perMonitor) * Workspaces.perMonitor;
        find = ""; picked = -1; chosen = Math.max(0, current); open = present = true;
    }
    // The key opens it, then moves on to the next one in use.
    function next(by) {
        if (!open) return show();
        for (let i = 1; i <= windows.length; i++) {
            const at = (chosen + i * by + windows.length * i) % windows.length;
            if (windows[at].length > 0 || at === current) return choose(at);
        }
    }
    function choose(index) { if (!open || index === chosen) return; chosen = index; picked = -1; }

    // Leaves for a workspace. It changes at once, behind the page.
    function go(index) {
        if (!open) return;
        chosen = index; open = false;
        if (index !== current) Switching.jump(base + index + 1);
        slow.restart();
    }
    function goWindow(window) {
        const at = windows.findIndex(list => list.includes(window));
        if (at < 0) return;
        go(at);
        Hyprland.dispatch(`hl.dsp.focus({ window = 'address:0x${window.address}' })`);
    }
    function enter() { const w = windows[chosen][picked]; if (w) goWindow(w); else go(chosen); }
    function leave() { if (open) go(Math.max(0, current)); }
    function done() { slow.stop(); present = false; }
    Timer { id: slow; interval: 1500; onTriggered: root.done() } // in case the page never says so

    function send(window, index) {
        if (window && index >= 0 && !windows[index].includes(window))
            Hyprland.dispatch(`hl.dsp.window.move({ workspace = '${base + index + 1}', follow = false, window = 'address:0x${window.address}' })`);
    }

    // Finding a window by app or title. Every match, in order.
    readonly property var matches: {
        const words = find.toLowerCase().trim().split(/\s+/).filter(w => w);
        if (words.length === 0) return [];
        return [].concat(...windows).filter(w => { const all = (app(w) + " " + Apps.title(app(w)) + " " + w.title).toLowerCase(); return words.every(word => all.includes(word)); });
    }
    function search(text) { find = text; step(0); }
    function step(by) {
        if (matches.length === 0) { picked = -1; return; }
        const now = matches.indexOf(windows[chosen][picked]);
        const window = matches[now < 0 ? 0 : (now + by + matches.length) % matches.length];
        chosen = windows.findIndex(list => list.includes(window)); picked = windows[chosen].indexOf(window);
    }
}
