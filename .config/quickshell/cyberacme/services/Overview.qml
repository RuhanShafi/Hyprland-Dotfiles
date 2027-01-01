pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.config

// The overview: whether it is open, what is chosen, and moving windows about. It has three views: the stack with its
// list, and Flip 3D with a card for each workspace or each window.
// Always ten places, 0 to 9, whichever screen it is on.
Singleton {
    id: root
    property bool open: false
    property bool present: false       // stays true until it has gone back to a workspace
    property string screen: ""
    property int chosen: 0
    property int picked: -1            // window within the chosen one, or -1
    property string find: ""
    property string view: "stack"      // or "workspaces" or "windows". Stays the same while it is open.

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
    // The places on show: all ten, or those in use, where you are, and an empty one you are leaving for.
    property int lone: -1
    readonly property var seats: windows.map((_, i) => i).filter(i => Config.overview.empty || windows[i].length > 0 || i === current || i === lone)
    onSeatsChanged: if (open && view === "stack" && !seats.includes(chosen)) { const near = seats.filter(i => i < chosen); choose(near.length > 0 ? near[near.length - 1] : seats[0]); }

    // ---- Flip 3D: a pile of cards that goes round. `turn` counts without end.
    property var order: []             // windows by when they were last used, as it was when this opened
    readonly property var cards: view === "windows" ? [].concat(...windows).sort((a, b) => rank(a) - rank(b)) : seats
    property int turn: 0
    readonly property int front: cards.length === 0 ? 0 : (turn % cards.length + cards.length) % cards.length
    property var facing: null
    signal flipped()
    signal placed(int by, bool gone)   // cards came or went: the same one has another number now
    // Windows by when they were last used. Hyprland has this too, but what it says arrives late, and going to another
    // workspace passes over a window there, so one counts once it has kept the keyboard for a moment.
    property var recent: []
    readonly property string active: Hyprland.activeToplevel?.address ?? ""
    onActiveChanged: if (active !== "") settle.restart()
    Timer { id: settle; interval: 250; onTriggered: root.used(root.active) }
    function used(address) { if (address !== "" && recent[0] !== address) recent = [address, ...recent.filter(a => a !== address)].slice(0, 60); }
    function rank(w) { const at = order.indexOf(w.address); return at < 0 ? 999 : at; }
    function face() {
        facing = cards[front] ?? null;
        if (facing === null) return;
        if (view !== "windows") { chosen = facing; picked = -1; return; }
        const at = windows.findIndex(list => list.includes(facing));
        if (at >= 0) { chosen = at; picked = windows[at].indexOf(facing); }
    }
    function flip(by) { if (!open || cards.length < 2) return; turn += by; face(); flipped(); }
    // The short way round.
    function bring(card) {
        const at = cards.indexOf(card), n = cards.length;
        if (at < 0) return;
        const by = ((at - front) % n + n) % n;
        if (by !== 0) flip(by > n / 2 ? by - n : by);
    }
    onCardsChanged: {
        if (!open || view === "stack" || cards.length === 0) return;
        const same = cards.indexOf(facing), next = same >= 0 ? same : Math.min(front, cards.length - 1), by = next - turn;
        turn = next; face(); placed(by, same < 0);
    }

    // ---- Letting go. Super and Tab open it and go on to the next one, and letting go of both goes there.
    property bool holding: false       // opened by the keys, and they have not both been let go since
    property bool tab: false
    property bool mod: false
    property bool begun: false         // the page has something to show
    function press(by) {
        tab = mod = true;
        const fresh = !open && !present;
        next(by);
        if (fresh && open && Config.overview.release) { holding = true; next(by); }
    }
    function release(key) {
        if (key === "tab") tab = false; else mod = false;
        if (tab || mod || !holding) return;
        holding = false;
        if (!open) return;
        const early = !begun;
        enter();
        if (early) done(); // a quick tap: it never showed, so there is nothing to put away
    }
    onOpenChanged: if (!open) holding = false

    function app(window) { return window?.lastIpcObject?.class || window?.wayland?.appId || ""; }

    function show() {
        const here = Popouts.focused();
        if (present || here === "" || Session.open) return;
        Popouts.close(); Shortcuts.close(); Clipboard.close(); Launcher.close(); Settings.close(); Hyprland.refreshToplevels();
        screen = here;
        base = Math.floor(((monitor?.activeWorkspace?.id ?? 1) - 1) / Workspaces.perMonitor) * Workspaces.perMonitor;
        view = ["workspaces", "windows"].includes(Config.overview.view) ? Config.overview.view : "stack";
        begun = holding = false; lone = -1; find = ""; picked = -1; chosen = Math.max(0, current);
        if (settle.running && !focus.running) used(active);
        const last = w => { const at = recent.indexOf(w.address); return at < 0 ? 100 + (w.lastIpcObject?.focusHistoryID ?? 99) : at; };
        order = [].concat(...windows).sort((a, b) => last(a) - last(b)).map(w => w.address);
        turn = view === "workspaces" ? Math.max(0, seats.indexOf(chosen)) : 0;
        if (view !== "stack") face();
        open = present = true;
    }
    // The key opens it, then moves on to the next one in use.
    function next(by) {
        if (!open) return show();
        if (view !== "stack") return flip(by);
        for (let i = 1; i <= windows.length; i++) {
            const at = (chosen + i * by + windows.length * i) % windows.length;
            if (windows[at].length > 0 || at === current) return choose(at);
        }
    }
    // The arrows. `plainly` is the wheel, which never goes through what was found.
    function down(by, plainly) {
        if (find !== "" && !plainly) return step(by);
        if (view !== "stack") return flip(by);
        const at = seats.indexOf(chosen); choose(seats[(at + by + seats.length) % seats.length]);
    }
    function across(by) {
        if (view !== "stack") return find !== "" ? step(by) : flip(by);
        const n = windows[chosen].length; if (n > 0) picked = (Math.max(by > 0 ? -1 : 0, picked) + by + n) % n;
    }
    function choose(index) { if (!open || index === chosen) return; chosen = index; picked = -1; }

    // Leaves for a workspace. It changes at once, behind the page.
    function go(index) {
        if (!open) return;
        open = false; lone = index; chosen = index;
        if (index !== current) Switching.jump(base + index + 1);
        slow.restart();
    }
    function goWindow(window) {
        const at = windows.findIndex(list => list.includes(window));
        if (at < 0) return;
        go(at); wanted = window.address; used(wanted); focus.restart();
    }
    // Once this has given the keyboard back, as Hyprland then returns to the window that had it.
    property string wanted: ""
    Timer { id: focus; interval: 90; onTriggered: if (!root.open) Hyprland.dispatch(`hl.dsp.focus({ window = 'address:0x${root.wanted}' })`) }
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
    // Not with letting go: Super is held then, so letters are shortcuts.
    readonly property bool finds: !Config.overview.release
    onFindsChanged: if (!finds) find = ""
    function search(text) { if (!finds) return; find = text; step(0); }
    function step(by) {
        if (matches.length === 0) { picked = -1; return; }
        const now = matches.indexOf(windows[chosen][picked]);
        const window = matches[now < 0 ? 0 : (now + by + matches.length) % matches.length];
        const at = windows.findIndex(list => list.includes(window));
        if (view === "stack") chosen = at; else bring(view === "windows" ? window : at);
        picked = windows[at].indexOf(window);
    }
}
