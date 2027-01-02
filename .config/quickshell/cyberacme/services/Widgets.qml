pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import qs.config

// What can be changed about each widget on the bars: its looks, when it shows, when it warns, and what clicks do.
// The bars, the editor on the bar and the Bars page all read this one list. What you chose is in Config.widgets.
Singleton {
    id: root

    // ---- The list. The first look is the widget's own drawing in modules/bar/items; the others are made in Looks.qml.
    // Options: `path` is a setting that already has a place elsewhere, and `looks` the looks it does something for.
    readonly property var heat: [["\u00b0C", "c"], ["\u00b0F", "f"]]
    readonly property var all: ({
        menu: { icon: "logo", acts: ["settings", "launcher", "overview", "session"], left: "settings", right: "session" },
        workspaces: {
            icon: "app-window", looks: [["windows", "Windows"], ["numbers", "Numbers"], ["dots", "Dots"], ["icons", "App icons"], ["one", "This one"]],
            options: [
                { key: "count", name: "How many", kind: "pick", options: [["In use", 0], ["5", 5], ["10", 10]], def: 0, looks: ["windows", "numbers", "dots", "icons"] },
                { key: "map", name: "Windows in small", note: "Draws the layout when there are several", kind: "flip", def: true, looks: ["windows"] },
                { key: "names", name: "Names", note: "Such as Web, Code, Chat. Empty for numbers", kind: "words", def: "", looks: ["windows", "numbers", "one"] }],
            acts: ["overview", "launcher"], left: null, scrolls: ["used", "ten"], scroll: "used" },
        wallpaper: { icon: "app-picture", options: [{ key: "spectrum", name: "Sound in the strip", note: "Bars that move with the music, on the horizontal bar", kind: "flip", path: "bar.spectrum" }] },
        status: { icon: "awake", acts: ["awake"], left: "awake" },
        drawer: {
            icon: "drawer", options: [
                { key: "style", part: "fixed", kind: "pick", options: [["Folded", "folded"]], def: "folded" }, // as a folded group
                { key: "count", name: "How many apps", note: "Beside the arrow, while the system tray is in it", kind: "flip", def: true },
                { key: "opens", name: "Opens", kind: "pick", options: [["On a click", "click"], ["When I point", "point"]], def: "click" },
                { key: "closes", name: "Closes", note: "Once you leave it", kind: "pick", options: [["At once", "leave"], ["After 5 s", "late"], ["On a click", "click"]], def: "click" },
                { key: "out", name: "Comes out by itself", note: "A widget in it that turns red", kind: "flip", def: true }],
            acts: ["menu"], left: "menu" },
        tray: { icon: "tray", looks: [["icons", "App icons"], ["number", "How many"], ["icon", "Icon"]], matters: "When one asks", acts: ["menu"], left: "menu" },
        servers: {
            icon: "server", looks: [["blocks", "Blocks"], ["icon", "Icon"], ["number", "How many"]], saves: true,
            options: [{ key: "hide", part: "when", name: "Show it", kind: "pick", options: [["Always", false], ["While one runs", true]], path: "servers.hide" },
                { key: "count", part: "when", name: "Services count too", note: "Such as tailscaled, while they are on", kind: "flip", path: "servers.count" }], rest: "drawer",
            acts: ["menu", "visit"], left: "menu", right: "visit" },
        bluetooth: {
            icon: "bluetooth", looks: [["full", "Batteries"], ["icon", "Icon"], ["names", "Names"]], matters: "While connected", saves: true,
            options: [{ key: "battery", name: "Battery of each device", note: "For those that say", kind: "flip", path: "bluetooth.battery", looks: ["full"] }],
            acts: ["menu", "bluetooth", "blueman"], left: "menu", right: "blueman" },
        volume: { icon: "volume", looks: [["blocks", "Blocks"], ["icon", "Icon"], ["number", "Number"], ["output", "With the output"]], matters: "After a change", options: [{ key: "sound", name: "Sound when it changes", note: "While nothing else plays", kind: "flip", path: "volume.sound" }], acts: ["menu", "mute", "microphone"], left: "menu", right: "mute", scroll: "volume" },
        battery: {
            icon: "battery", looks: [["full", "Battery"], ["icon", "Icon"], ["number", "Number"], ["blocks", "Blocks"], ["time", "Time left"]], matters: "When low",
            warn: { from: 0, to: 60, low: true, hot: "battery.critical", least: 5, most: 50 }, acts: ["menu", "power", "session"], left: "menu", right: "session" },
        notifications: { icon: "bell", looks: [["full", "How many"], ["icon", "Icon"], ["app", "Last app"]], matters: "While one waits", acts: ["menu", "silence", "clear"], left: "menu", right: "silence" },
        music: {
            icon: "music", looks: [["full", "Filling bar"], ["icon", "Icon"], ["title", "Title"], ["cover", "Cover"], ["buttons", "Buttons"]], matters: "While it plays", saves: true,
            options: [
                { key: "length", name: "Length", kind: "pick", options: [["Short", 340], ["Normal", 460], ["Long", 620]], def: 460, looks: ["full", "title", "cover"] },
                { key: "artist", name: "Artist", kind: "flip", def: true, looks: ["full", "cover"] },
                { key: "fill", name: "Shows how far", note: "The bar fills as the song plays", kind: "flip", def: true, looks: ["full"] },
                { key: "players", name: "Only these players", note: "Such as Spotify, Firefox. Also for the media keys", kind: "words", def: "", hint: "All of them" }],
            acts: ["menu", "pause", "next", "previous"], left: "menu", right: "pause", scrolls: ["volume", "song"] },
        cpu: { icon: "app-settings", looks: [["graph", "Graph"], ["icon", "Icon"], ["number", "Number"], ["blocks", "Blocks"]], matters: "When high", saves: true, warn: { from: 0, to: 100, notify: true }, acts: ["menu", "monitor"], left: "menu" },
        memory: {
            icon: "storage", looks: [["blocks", "Blocks"], ["icon", "Icon"], ["number", "Number"], ["graph", "Graph"]], matters: "When high", saves: true, warn: { from: 0, to: 100, notify: true },
            options: [{ key: "unit", name: "Show", kind: "pick", options: [["%", "percent"], ["GB", "gb"]], def: "percent", looks: ["blocks", "number", "graph"] }], acts: ["menu", "monitor"], left: "menu" },
        temperature: {
            icon: "temperature", looks: [["number", "Number"], ["icon", "Icon"], ["blocks", "Blocks"], ["graph", "Graph"]], matters: "When hot", saves: true, warn: { from: 30, to: 100, hot: "temperature.critical", least: 60, most: 100, step: 5, notify: true },
            options: [{ key: "unit", name: "Units", kind: "pick", options: heat, def: "c" }], acts: ["menu", "monitor"], left: "menu" },
        network: {
            icon: "wifi", looks: [["full", "Everything"], ["icon", "Icon"], ["name", "Name"], ["speed", "Speed"], ["graph", "Graph"]], matters: "Weak or offline", saves: true,
            options: [
                { key: "unit", name: "Speed in", kind: "pick", options: [["Bytes", "bytes"], ["Bits", "bits"]], def: "bytes", looks: ["full", "speed", "graph"] },
                { key: "way", name: "Which way", kind: "pick", options: [["Down", "down"], ["Up", "up"], ["Both", "both"]], def: "both", looks: ["full", "speed"] },
                { key: "idle", name: "Only the icon when idle", note: "Below 10 KB a second", kind: "flip", def: false, looks: ["full", "name", "speed", "graph"] },
                { key: "vpn", name: "Show a VPN", note: "A shield while one is on", kind: "flip", def: false },
                { key: "alarm", part: "warn", name: "Turn red when", kind: "pick", options: [["Never", "never"], ["Offline", "offline"], ["Or weak", "weak"]], def: "never" }],
            acts: ["menu", "wifi", "address"], left: "menu" },
        weather: {
            icon: "cloud", looks: [["number", "Number"], ["icon", "Icon"], ["words", "In words"], ["rain", "Rain"]], matters: "Before rain", saves: true,
            options: [{ key: "unit", name: "Units", kind: "pick", options: heat, def: "c", looks: ["number", "words"] }, { key: "feels", name: "What it feels like", note: "Instead of the temperature", kind: "flip", def: false, looks: ["number", "words"] }],
            acts: ["menu", "forecast"], left: "menu" },
        clock: {
            icon: "app-calendar", looks: [["full", "Date and time"], ["time", "Time"], ["places", "Two places"], ["next", "Next event"], ["blocks", "Blocks"], ["week", "With the week"]], matters: "Near an event",
            options: [
                { key: "place", name: "Second place", note: "A city", kind: "words", def: "London", looks: ["places"] },
                { key: "hours", name: "Hours", kind: "pick", options: [["24", 24], ["12", 12]], def: 24 },
                { key: "seconds", name: "Seconds", kind: "flip", def: false },
                { key: "soon", name: "Next event", note: "How long before it starts", kind: "pick", options: [["Off", 0], ["30 min", 30], ["1 h", 60], ["3 h", 180]], path: "calendar.soon", looks: ["full", "next"] }],
            acts: ["menu", "timer", "time"], left: "menu" },
        // The ones you can have several of. What you chose is in Config.bar.extras, by name.
        group: { icon: "group", options: [
            { key: "style", name: "Style", note: "Folded is one sign. Joined is one block", kind: "pick", options: [["Folded", "folded"], ["Joined", "joined"]], def: "joined" },
            { key: "name", name: "Name", kind: "words", def: "", hint: "Group" },
            { key: "sign", name: "Sign", kind: "pick", options: [["Symbol", "symbol"], ["First one", "first"], ["How many", "number"], ["Name", "name"]], def: "symbol", folded: true },
            { key: "opens", name: "Opens", kind: "pick", options: [["On a click", "click"], ["When I point", "point"]], def: "click", folded: true },
            { key: "closes", name: "Closes", note: "Once you leave it", kind: "pick", options: [["At once", "leave"], ["After 5 s", "late"], ["On a click", "click"]], def: "click", folded: true },
            { key: "out", name: "Comes out by itself", note: "One that turns red, such as a crashed server", kind: "flip", def: true, folded: true }] },
        line: { icon: "line", options: [{ key: "style", name: "Style", kind: "pick", options: [["Line", "line"], ["Blocks", "blocks"], ["Dot", "dot"]], def: "line" }] },
        gap: { icon: "gap", options: [{ key: "size", name: "Size", note: "Those that fill share the room that is left", kind: "pick", options: [["Fills", "fill"], ["Small", "small"], ["Medium", "medium"], ["Large", "large"]], def: "fill" }] },
        // The ones you made. All of it is in Config.own.widgets, by name.
        own: {
            icon: "add", rest: "hide", looks: [["number", "What it says"], ["blocks", "Blocks"], ["graph", "Graph"], ["icon", "Icon"]],
            options: [
                { key: "name", part: "make", name: "Name", kind: "words", def: "New widget" },
                { key: "command", part: "make", name: "Command", kind: "words", def: "", hint: "checkupdates | wc -l" },
                { key: "every", part: "make", name: "Again every", kind: "pick", options: [["10 s", 10], ["1 min", 60], ["10 min", 600], ["1 h", 3600], ["Once", 0]], def: 600 },
                { key: "icon", part: "make", name: "Sign", kind: "sign", def: "app-terminal" },
                { key: "full", part: "make", name: "Full at", note: "The number that fills the blocks or graph", kind: "words", def: "100", looks: ["blocks", "graph"] },
                { key: "hide", part: "when", name: "Hide when it says", note: "It also hides when nothing is printed", kind: "words", def: "", hint: "0" },
                { key: "above", part: "when", name: "Red above", kind: "words", def: "", hint: "Never" },
                { key: "hold", part: "when", name: "Hold on battery", note: "Runs again when you plug in", kind: "flip", def: false }],
            acts: ["again"], left: "none", right: "again" }
    })
    function about(name) { const kind = Registry.kind(name); return kind === "own" ? Object.assign({}, all.own, { icon: get(name, "icon") }) : all[kind] ?? null; }
    function title(name) { return (["group", "own"].includes(Registry.kind(name)) && get(name, "name")) || (Registry.about(name)?.title ?? ""); }

    // ---- Every setting of a widget, in one shape: the ones above, and those most of them have.
    readonly property var defs: {
        const out = {};
        for (const name in all) {
            const w = all[name], d = out[name] = {};
            if (w.looks) d.look = { name: "Look", kind: "pick", options: w.looks.map(l => [l[1], l[0]]), def: w.looks[0][0] };
            for (const o of w.options ?? []) d[o.key] = o;
            if (w.matters) d.when = { part: "when", name: "Show it", kind: "pick", options: [["Always", "always"], [w.matters, "matters"], ["When I point", "point"]], def: "always" };
            if (w.matters || w.rest) d.rest = { part: "when", name: "While not in use", note: "It comes back by itself", kind: "pick", options: [["Hidden", "hide"], ["In the drawer", "drawer"]], def: w.rest ?? "hide" };
            if (w.saves && Power.present) d.unplugged = { part: "when", name: "On battery", kind: "pick", options: [["The same", "same"], ["Icon", "icon"], ["Hide", "hide"]], def: "same" };
            if (w.warn) {
                d.warm = { part: "line", name: "Warning", kind: "line", def: w.warn.low ? w.warn.from : w.warn.to };
                d.hot = { part: "line", name: "Red", kind: "line", path: w.warn.hot, def: w.warn.to };
                if (w.warn.notify) d.alert = { part: "warn", name: "At the red line", kind: "pick", options: [["Turn red", "red"], ["And notify", "notify"], ["Nothing", "none"]], def: "red" };
            }
            if (!w.acts) continue;
            const picks = w.acts.concat("none", "command").map(a => [acts[a].name, a]);
            for (const b of ["left", "right", "middle"]) {
                if (w[b] === null) continue;
                d[b] = { part: "click", name: { left: "Click", right: "Right click", middle: "Middle click" }[b], kind: "pick", options: picks, def: w[b] ?? "none" };
                d[b + "Run"] = { part: "click", name: "Command", note: "For the " + { left: "click", right: "right click", middle: "middle click" }[b], kind: "words", def: "", hint: "kitty btop", with: b };
            }
            d.scroll = { part: "click", name: "Scroll", kind: "pick", options: [...new Set((w.scrolls ?? []).concat("volume", "brightness", "none"))].map(s => [turns[s].name, s]), def: w.scroll ?? "none" };
        }
        return out;
    }
    // The ones to show for a part ("" for what it shows), leaving out those that would do nothing now.
    function list(name, part) {
        const own = defs[Registry.kind(name)] ?? {};
        return Object.keys(own).filter(key => {
            const d = own[key];
            return key !== "look" && (key !== "rest" || (Bars.drawer && hides(name))) && (!d.folded || get(name, "style") === "folded") && (d.part ?? "") === part && (!d.looks || d.looks.includes(get(name, "look"))) && (!d.with || get(name, d.with) === "command");
        });
    }
    function def(name, key) { return defs[Registry.kind(name)]?.[key] ?? null; }
    // Where its settings are.
    function kept(name) { return Registry.kind(name) === "own" ? Config.own.widgets : Bars.made(name) ? Config.bar.extras : Config.widgets; }
    // A screen with bars of its own has its own looks: those of `screen`, or else the one you are changing.
    function get(name, key, screen) {
        const d = def(name, key);
        if (!d) return undefined;
        if (d.path) return Config.value(d.path);
        if (key === "look") { const own = Config.bar.screens[screen ?? Bars.screen]?.looks?.[name]; if (own !== undefined && fits(d, own)) return own; }
        const v = kept(name)[name]?.[key];
        return v !== undefined && fits(d, v) ? v : d.def;
    }
    function fits(d, v) { return d.kind === "pick" ? d.options.some(o => o[1] === v) : typeof v === typeof d.def; }
    function set(name, key, value) {
        const d = def(name, key);
        if (!d) return false;
        if (d.path) return Settings.set(d.path, value);
        if (!fits(d, value)) return false;
        if (key === "look" && Bars.own(Bars.screen)) {
            const mine = Object.assign({}, Config.bar.screens[Bars.screen]), looks = Object.assign({}, mine.looks, { [name]: value });
            if (value === (kept(name)[name]?.look ?? d.def)) delete looks[name];
            mine.looks = looks;
            return Config.set("bar.screens", Object.assign({}, Config.bar.screens, { [Bars.screen]: mine }), name + key);
        }
        const many = Bars.made(name), next = Object.assign({}, kept(name)[name]);
        if (value === d.def) delete next[key]; else next[key] = value;
        if (Registry.kind(name) === "own") return Config.set("own.widgets", Object.assign({}, Config.own.widgets, { [name]: next }), name + key);
        if (many) return Config.set("bar.extras", tidy(name, next), name + key);
        return Config.set("widgets." + name, next, key);
    }
    // All of the extras, with these for one of them.
    function tidy(name, mine) { const out = Object.assign({}, Config.bar.extras); if (Object.keys(mine).length > 0) out[name] = mine; else delete out[name]; return out; }
    function initial(name, key) { const d = def(name, key); return d.path ? Config.initial(d.path) : d.def; }
    function changed(name, key) { return !Config.same(get(name, key), initial(name, key)); }
    function reset(name, key) { set(name, key, initial(name, key)); }
    readonly property var touched: Bars.widgets.concat(Object.keys(Config.bar.extras).filter(n => Registry.about(n)?.made)).filter(n => Object.keys(defs[Registry.kind(n)]).some(k => changed(n, k)))
    function resetAll(name) {
        const screens = JSON.parse(JSON.stringify(Config.bar.screens));
        if (screens[Bars.screen]?.looks) delete screens[Bars.screen].looks[name];
        // What it runs, its name and its sign stay.
        if (Registry.kind(name) === "own") { const mine = Config.own.widgets[name], keep = {}; for (const k of ["name", "command", "every", "icon"]) if (k in mine) keep[k] = mine[k]; Config.setAll([["own.widgets", Object.assign({}, Config.own.widgets, { [name]: keep })], ["bar.screens", screens]]); return; }
        // A group keeps what is in it.
        if (Bars.made(name)) { const list = Config.bar.extras[name]?.items; Config.set("bar.extras", tidy(name, list ? { items: list } : {}), ""); return; }
        const paths = ["widgets." + name].concat(Object.values(defs[name]).map(d => d.path).filter(p => p));
        Config.setAll(paths.map(p => [p, Config.initial(p)]).concat([["bar.screens", screens]]));
    }

    // ---- What clicks and the wheel do
    readonly property var acts: ({
        none: { name: "Nothing", run: () => {} },
        command: { name: "Command", run: () => {} },
        menu: { name: "Its menu", run: item => { if (item.popout !== "") Popouts.toggle(item.popout, item.bar.screen.name, item.middle(), item.bar.side); } },
        again: { name: "Run again", run: item => Own.run(item.moduleId) },
        settings: { name: "Settings", run: () => Settings.toggle() },
        launcher: { name: "Launcher", run: () => Launcher.toggle() },
        overview: { name: "Overview", run: () => Overview.next(1) },
        session: { name: "Power screen", run: () => Session.toggle() },
        awake: { name: "Let it sleep", run: () => { if (Awake.on) Awake.toggle(); } },
        visit: { name: "Open the last one", run: () => Servers.visitLast() },
        bluetooth: { name: "On or off", run: () => { if (BluetoothInfo.adapter) BluetoothInfo.adapter.enabled = !BluetoothInfo.adapter.enabled; } },
        blueman: { name: "Manager", run: () => Quickshell.execDetached(["blueman-manager"]) },
        mute: { name: "Mute", run: () => Audio.toggleMute() },
        microphone: { name: "Microphone", run: () => Microphone.toggleMute() },
        power: { name: "Power mode", run: () => PowerMode.next() },
        silence: { name: "Silence", run: () => Notifications.toggleSilence() },
        clear: { name: "Clear all", run: () => Notifications.clear() },
        pause: { name: "Pause", run: () => Media.toggle() },
        next: { name: "Next", run: () => Media.skip(1) },
        previous: { name: "Previous", run: () => Media.skip(-1) },
        monitor: { name: "Btop", run: () => Quickshell.execDetached(["kitty", "btop"]) },
        wifi: { name: "Wi-Fi on or off", run: () => NetworkDetails.setWifi(!NetworkDetails.wifiOn) },
        address: { name: "Copy address", run: () => Quickshell.execDetached(["sh", "-c", "ip -4 route get 1.1.1.1 | sed -n 's/.* src \\([0-9.]*\\).*/\\1/p' | tr -d '\\n' | wl-copy"]) },
        forecast: { name: "Check again", run: () => Weather.refresh() },
        timer: { name: "Timer", run: () => Focus.toggle() },
        time: { name: "Copy time", run: () => Quickshell.execDetached(["wl-copy", "--", Qt.formatDateTime(new Date(), "yyyy-MM-dd HH:mm")]) }
    })
    readonly property var turns: ({
        none: { name: "Nothing", run: () => {} },
        volume: { name: "Volume", run: by => Audio.step(by) },
        brightness: { name: "Brightness", run: by => Brightness.step(by) },
        used: { name: "Those in use", run: (by, item) => Workspaces.step(item.bar.monitor, -by) },
        ten: { name: "All ten", run: (by, item) => Workspaces.step(item.bar.monitor, -by, 10) },
        song: { name: "Song", run: by => Media.skip(-by) }
    })
    function click(item, button) {
        if (Registry.kind(item.moduleId) === "group") { if (button === "left") openGroup(item); return; }
        const what = get(item.moduleId, button);
        if (what === "command") { const run = get(item.moduleId, button + "Run").trim(); if (run) Quickshell.execDetached(["sh", "-c", run]); }
        else if (what) acts[what].run(item);
    }
    // A folded group, or the drawer.
    function openGroup(item) {
        if (item.popout !== "group") { acts.menu.run(item); return; }
        if (Popouts.current === "group" && Popouts.subject !== item.moduleId) Popouts.close();
        if (Popouts.current !== "group") Popouts.subject = item.moduleId;
        Popouts.toggle("group", item.bar.screen.name, item.middle(), item.bar.side);
    }
    function scroll(item, by) { const what = get(item.moduleId, "scroll"); if (what) turns[what].run(by, item); }

    // ---- How it is doing: 0 fine, 1 a warning, 2 red
    readonly property real load: { const last = SystemStats.cpuHistory.slice(-3); return last.length ? last.reduce((a, b) => a + b, 0) / last.length * 100 : 0; }
    function level(name) { return name === "cpu" ? load : name === "memory" ? SystemStats.memory * 100 : name === "temperature" ? SystemStats.degrees : name === "battery" ? Power.percent : NaN; }
    function state(name) {
        // Folded, a group is red for one that does not come out. So is the drawer.
        if (Bars.holds(name)) return get(name, "style") === "folded" && !get(name, "out") && Bars.members(name).some(n => mood(n) === 2) ? 2 : 0;
        if (Registry.kind(name) === "own") return Own.warns(name) ? 2 : 0;
        if (name === "servers") return Servers.alarm ? 2 : 0;
        if (name === "network") { const on = get(name, "alarm"); return on !== "never" && !Network.online ? 2 : on === "weak" && weak ? 1 : 0; }
        const w = about(name)?.warn, v = level(name);
        if (!w || isNaN(v)) return 0;
        const warm = get(name, "warm"), hot = get(name, "hot");
        if (w.low) return Power.plugged || !Power.present ? 0 : v <= hot ? 2 : v <= warm ? 1 : 0;
        // At the very end a line is off, as 100% is nothing unusual for a moment. Too hot has no end.
        return v >= hot && (hot < w.to || w.hot) ? 2 : v >= warm && warm < w.to ? 1 : 0;
    }
    function mood(name) { return get(name, "alert") === "none" ? 0 : state(name); }
    readonly property bool weak: Network.online && !Network.isWired && Network.signal < 30
    readonly property bool quiet: Network.downHistory.slice(-5).every(v => v < 0.2) && Network.upHistory.slice(-5).every(v => v < 0.2)

    // One notification each time it gets there, and not again until it has been fine for a while.
    component Alert: QtObject {
        property string name
        property string words
        property double last: 0
        readonly property bool red: root.get(name, "alert") === "notify" && root.state(name) === 2
        onRedChanged: {
            if (red && Date.now() - last > 300000) Quickshell.execDetached(["notify-send", "-a", "CyberAcme", words, "Now " + root.says(name, root.level(name))]);
            last = Date.now();
        }
    }
    readonly property list<QtObject> alerts: [
        Alert { name: "cpu"; words: "The processor is busy" },
        Alert { name: "memory"; words: "Memory is nearly full" },
        Alert { name: "temperature"; words: "The processor is hot" }]

    // ---- Whether it shows
    readonly property bool unplugged: Power.present && !Power.plugged
    property bool heard: false         // the volume changed a moment ago
    property bool settled: false
    Timer { interval: 3000; running: true; onTriggered: root.settled = true }
    Timer { id: still; interval: 4000; onTriggered: root.heard = false }
    readonly property string sound: Audio.percent + " " + Audio.muted
    onSoundChanged: if (settled) { heard = true; still.restart(); }
    function matters(name) {
        const own = {
            bluetooth: () => BluetoothInfo.connected.length > 0, volume: () => heard || Audio.muted, battery: () => unplugged && Power.percent <= Math.max(Config.battery.warn, get("battery", "warm")),
            notifications: () => Notifications.count > 0, tray: () => SystemTray.items.values.some(i => i.status === Status.NeedsAttention), music: () => Media.playing, network: () => !Network.online || weak, weather: () => Weather.wet !== null && Weather.wet.chance >= 50 && Weather.wet.hours <= 3,
            clock: () => Agenda.near || Focus.active
        };
        return name in own ? own[name]() : state(name) > 0;
    }
    // Could it go away when it is not in use?
    function hides(name) { return name === "servers" ? Config.servers.hide : Registry.kind(name) === "own" || get(name, "when") === "matters"; }
    // Not in use now, so it is in the drawer instead of on the bar, if that screen has one. Not when there is nothing of it.
    function rests(name, screen) {
        if (get(name, "rest") !== "drawer" || isEdited(name) || !hides(name) || !Bars.has(screen, "drawer") || (unplugged && get(name, "unplugged") === "hide")) return false;
        if (name === "servers") return Servers.count === 0 && !Servers.alarm;
        if (Registry.kind(name) === "own") return Own.hidden(name);
        const gone = { music: () => !Media.present, battery: () => !Power.present, bluetooth: () => !BluetoothInfo.present, tray: () => SystemTray.items.values.length === 0 };
        return !matters(name) && !(name in gone && gone[name]());
    }
    function shows(name, bar) {
        if (isEdited(name)) return true;
        if (bar.drawer && rests(name, bar.screen?.name ?? "")) return true;
        if (Registry.kind(name) === "own" && Own.hidden(name)) return false;
        if (!Config.bar.twice && elsewhere(name, bar.screen?.name ?? "")) return false;
        if (unplugged && get(name, "unplugged") === "hide") return false;
        const when = get(name, "when") ?? "always";
        return when === "always" || (when === "point" ? bar.pointed : matters(name));
    }
    // It is also on the screen you are on now, and only wanted there.
    function elsewhere(name, screen) {
        const now = Popouts.focused();
        return Quickshell.screens.length > 1 && now !== "" && now !== screen && !Bars.stay.includes(name) && name !== "wallpaper" && !Bars.made(name) && Bars.has(now, name);
    }
    function look(name, screen) {
        const mine = get(name, "look", screen) ?? "";
        if (isEdited(name)) return mine;
        return (unplugged && get(name, "unplugged") === "icon") || (name === "network" && Network.online && quiet && get(name, "idle")) ? "icon" : mine;
    }

    // ---- The editor on the bar
    property var items: []             // every widget on the bars
    property var under: null           // the one under the pointer
    property string editing: ""
    property string bar: "top"         // the bar it is on
    property int from: 0               // how much there was to undo when it opened
    function isEdited(name) { return editing === name && Popouts.current === "edit"; }
    function edit(item) {
        if (!item) return false;
        if (isEdited(item.moduleId) && Popouts.screen === item.bar.screen.name) { Popouts.close(); return true; }
        Popouts.close();
        editing = item.moduleId; Bars.screen = item.bar.screen.name; bar = item.bar.side; from = Config.past.length;
        Popouts.toggle("edit", item.bar.screen.name, item.middle(), item.bar.side);
        return true;
    }
    function editNamed(name) { const here = items.filter(i => i.moduleId === name && i.bar.spot === undefined); return edit(here.find(i => i.bar.screen.name === Popouts.focused()) ?? here[0] ?? null); }

    // ---- How readings are written
    function degrees(c, unit) { return isNaN(c) ? "-" : Math.round(unit === "f" ? c * 9 / 5 + 32 : c) + "\u00b0"; }
    function says(name, v) { return name === "temperature" ? degrees(v, get(name, "unit")) : Math.round(v) + "%"; }
    function speed(bytes) { return Network.short(get("network", "unit") === "bits" ? bytes * 8 : bytes); }
    readonly property string memory: get("memory", "unit") === "gb" ? (SystemStats.used / 1073741824).toFixed(1) + " GB" : Math.round(SystemStats.memory * 100) + "%"
    readonly property string weather: !Weather.fresh ? "-" : degrees(get("weather", "feels") ? Weather.feels : Weather.degrees, get("weather", "unit"))
    SystemClock { id: clock; precision: root.get("clock", "seconds") ? SystemClock.Seconds : SystemClock.Minutes }
    readonly property date now: clock.date
    function time(date) { const s = get("clock", "seconds") ? ":ss" : ""; return Qt.formatDateTime(date, get("clock", "hours") === 12 ? "h:mm" + s + " AP" : "HH:mm" + s); }
    readonly property int week: { const d = new Date(Date.UTC(now.getFullYear(), now.getMonth(), now.getDate())); d.setUTCDate(d.getUTCDate() + 4 - (d.getUTCDay() || 7)); return Math.ceil(((d - Date.UTC(d.getUTCFullYear(), 0, 1)) / 86400000 + 1) / 7); }
}
