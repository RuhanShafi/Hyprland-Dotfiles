pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.config

// Whole bars to switch between: what is on them, looks, groups and sizes. The bars always are the one in use, so what you
// change belongs to it. When another takes over, it is kept in Config.presets.saved.
Singleton {
    id: root
    readonly property var saved: Config.presets.saved
    readonly property var list: saved.list ?? {}
    readonly property var names: Object.keys(list)
    readonly property string current: saved.use ?? ""
    readonly property var keeps: ["top", "rail", "extras", "screens", "off", "spectrum", "topSize", "railSize"]
    readonly property var whens: [["Never", "never"], ["Monitor", "monitor"], ["Game", "game"], ["Battery", "battery"], ["Below 20%", "low"], ["Otherwise", "else"]]
    function title(id) { return list[id]?.name || "Preset"; }

    // The bars as they are, as what differs from the defaults.
    function now() {
        const bar = {}, widgets = {};
        for (const k of keeps) if (!Config.same(Config.bar[k], Config.defaults.bar[k])) bar[k] = Config.bar[k];
        for (const n in Config.widgets) if (Object.keys(Config.widgets[n]).length > 0) widgets[n] = Config.widgets[n];
        return { bar: bar, widgets: widgets };
    }
    // What a preset has, also the one in use.
    function look(id) { const p = id === current ? now() : list[id] ?? {}; return { bar: Object.assign({}, Config.defaults.bar, p.bar), widgets: p.widgets ?? {} }; }
    function count(id) { const b = look(id).bar, all = b.top.concat(b.rail); return [...new Set(all.concat(...all.map(n => b.extras[n]?.items ?? (n === "drawer" ? ["tray"] : []))))].filter(n => !n.includes(":") || n.startsWith("own:")).length; }

    function use(id, byItself) {
        if (!(id in list) || id === current) return false;
        const next = JSON.parse(JSON.stringify(saved)), p = next.list[id];
        if (current in next.list) Object.assign(next.list[current], now());
        next.back = byItself ? next.back || current : ""; next.use = id;
        if (byItself === "back") next.back = "";
        const pairs = keeps.map(k => ["bar." + k, Config.sameKind(p.bar?.[k], Config.defaults.bar[k]) ? p.bar[k] : Config.defaults.bar[k]]);
        for (const n in Config.defaults.widgets) pairs.push(["widgets." + n, p.widgets?.[n] ?? {}]);
        Popouts.close();
        if (!Config.setAll([...pairs, ["presets.saved", next]])) return false;
        Osd.show("preset", { name: title(id) });
        return true;
    }
    function named(name) { return names.find(id => id === name || title(id).toLowerCase() === name.toLowerCase()) ?? ""; }
    function byKey(n) { const id = names.find(i => list[i].key === n); if (id) use(id); return id !== undefined; }

    function fresh() { let i = 1; while (("mine" + i) in list) i++; return "mine" + i; }
    function write(change) { const next = JSON.parse(JSON.stringify(saved)); change(next); return Config.set("presets.saved", next, ""); }
    // The bars as they are, under a new name. That one is in use from then on.
    function keep() { const id = fresh(); return write(s => { if (s.list[s.use]) Object.assign(s.list[s.use], now()); s.list[id] = Object.assign({ name: unused("New preset"), key: 0, when: "never" }, now()); s.use = id; s.back = ""; }) ? id : ""; }
    function copy(id) { const made = fresh(), from = id === current ? now() : { bar: list[id].bar, widgets: list[id].widgets }; return write(s => s.list[made] = Object.assign({ name: unused(title(id)), key: 0, when: "never" }, JSON.parse(JSON.stringify(from)))) ? made : ""; }
    function unused(name) { const taken = names.map(title); if (!taken.includes(name)) return name; let i = 2; while (taken.includes(name + " " + i)) i++; return name + " " + i; }
    function remove(id) { return id !== current && names.length > 1 && write(s => { delete s.list[id]; if (s.back === id) s.back = ""; }); }
    function rename(id, name) { const n = name.trim().slice(0, 24); return n !== "" && n !== title(id) && write(s => s.list[id].name = n); }
    // A key or an occasion belongs to one preset.
    function give(id, what, value) { return write(s => { if (value !== 0 && value !== "never") for (const i in s.list) if (s.list[i][what] === value) s.list[i][what] = what === "key" ? 0 : "never"; s.list[id][what] = value; }); }
    function when(what) { return names.find(i => list[i].when === what) ?? ""; }

    // ---- Switching by itself. Only when something changes, so what you pick by hand stays.
    readonly property bool low: Widgets.unplugged && Power.percent <= 20
    // Told by what the window calls itself: Steam's and Wine's games, and apps that say they are games.
    function isGame(app) { const a = (app ?? "").toLowerCase(); return a !== "" && a !== "steam" && (/^steam_app_|^gamescope$|\.exe$|^minecraft/.test(a) || (DesktopEntries.heuristicLookup(app)?.categories ?? []).includes("Game")); }
    readonly property bool game: when("game") !== "" && ToplevelManager.toplevels.values.some(t => isGame(t.appId))
    readonly property string wanted: (game ? when("game") : "") || (low ? when("low") : "") || (Widgets.unplugged ? when("battery") : "") || (Quickshell.screens.length > 1 ? when("monitor") : "")
    property bool settled: false
    onWantedChanged: if (settled) soon.restart()
    Timer { interval: 4000; running: true; onTriggered: { root.settled = true; soon.restart(); } }
    Timer {
        id: soon
        interval: 1200
        onTriggered: {
            if (Config.problem !== "") return;
            if (root.wanted !== "") root.use(root.wanted, true);
            else if ((root.saved.back ?? "") !== "") root.use(root.when("else") || root.saved.back, "back") || root.write(s => s.back = "");
        }
    }

    // ---- As a file. Commands stay out of it both ways, so a file from someone else can never run anything.
    function clean(p) {
        const bar = {}, widgets = {}, plain = list => list.filter(n => typeof n === "string" && !n.startsWith("own:"));
        for (const k of keeps) if (k !== "screens" && Config.sameKind(p?.bar?.[k], Config.defaults.bar[k])) bar[k] = JSON.parse(JSON.stringify(p.bar[k]));
        for (const k of ["top", "rail"]) if (bar[k]) bar[k] = plain(bar[k]);
        for (const g in bar.extras ?? {}) { if (typeof bar.extras[g] !== "object" || bar.extras[g] === null) delete bar.extras[g]; else if (Array.isArray(bar.extras[g].items)) bar.extras[g].items = plain(bar.extras[g].items); }
        for (const n in p?.widgets ?? {}) if (n in Config.defaults.widgets && Config.sameKind(p.widgets[n], {})) {
            const w = Object.assign({}, p.widgets[n]);
            for (const b of ["left", "right", "middle"]) { delete w[b + "Run"]; if (w[b] === "command") delete w[b]; }
            widgets[n] = w;
        }
        return { bar: bar, widgets: widgets };
    }
    FileView {
        id: file
        blockLoading: true; printErrors: false
    }
    function save(path) { file.path = path; file.setText(JSON.stringify(Object.assign({ cyberacmePreset: 2, name: title(current) }, clean(now())), null, 2) + "\n"); }
    function load(path) {
        file.path = ""; file.path = path; file.reload(); file.waitForJob(); // or it still has the one before
        let data; try { data = JSON.parse(file.text()); } catch (error) { return "That file could not be read"; }
        if (!data?.cyberacmePreset) return "That is not a preset";
        if (!(data.cyberacmePreset >= 2)) Config.moved(data);
        const id = fresh();
        return write(s => s.list[id] = Object.assign({ name: unused(String(data.name || "Preset").slice(0, 24)), key: 0, when: "never" }, clean(data))) ? "" : "That preset could not be kept";
    }
}
