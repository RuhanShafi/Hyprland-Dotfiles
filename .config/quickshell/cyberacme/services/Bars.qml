pragma Singleton
import QtQuick
import Quickshell
import qs.config

// What is on each bar, and everything that moves it. Config.bar.top and Config.bar.rail hold names in order.
// Gaps, dividers and groups have a number, such as "gap:1", and what you chose for them is in Config.bar.extras,
// where a group also has the widgets in it: { "group:1": { items: ["volume", "battery"], style: "joined" } }. So does the
// drawer, which there is one of: { drawer: { items: ["tray", "cpu"] } }. It is the same one on every screen.
Singleton {
    id: root
    readonly property var extras: Config.bar.extras
    // A screen can have bars of its own, in Config.bar.screens. What moves things here works on those of `screen`.
    property string screen: ""
    function own(screen) { return screen !== "" && screen in Config.bar.screens; }
    function on(screen, bar) { const mine = Config.bar.screens[screen]?.[bar]; return Registry.usable(Array.isArray(mine) ? mine : Config.bar[bar]); }
    function of(screen, key) { const mine = Config.bar.screens[screen]?.[key]; return mine !== undefined && Config.sameKind(mine, Config.bar[key]) ? mine : Config.bar[key]; }
    readonly property var top: on(screen, "top")
    readonly property var rail: on(screen, "rail")
    function has(screen, name) {
        return ["top", "rail"].some(b => Sides.on(screen, b) && on(screen, b).some(n => n === name || (Registry.kind(n) === "group" && members(n).includes(name))));
    }
    // What waits in the drawer of a screen while it is not in use, wherever it is otherwise.
    function resting(screen) {
        const bars = [].concat(...["top", "rail"].filter(b => Sides.on(screen, b)).map(b => on(screen, b))), all = bars.concat(...bars.filter(n => Registry.kind(n) === "group").map(members));
        return [...new Set(all.concat(all.includes("drawer") ? members("drawer") : []))].filter(n => Widgets.rests(n, screen));
    }
    // Everything on any screen, also in groups.
    readonly property var everywhere: { const bars = [].concat(...["", ...Object.keys(Config.bar.screens)].map(s => on(s, "top").concat(on(s, "rail")))); const all = bars.concat(...bars.filter(n => Registry.kind(n) === "group").map(members)); return [...new Set(all.includes("drawer") ? all.concat(members("drawer")) : all)]; }
    // Everything there is, without what you can have several of.
    readonly property var widgets: Object.keys(Registry.items).filter(n => !Registry.items[n].made).concat(Object.keys(Config.own.widgets).filter(n => Registry.kind(n) === "own"))
    readonly property var groups: top.concat(rail).filter(n => Registry.kind(n) === "group")
    // What widgets can be in: the groups, and the drawer while it is on a bar or in a group.
    readonly property bool drawer: top.includes("drawer") || rail.includes("drawer") || groups.some(g => members(g).includes("drawer"))
    readonly property var holders: groups.concat(drawer ? ["drawer"] : [])
    function holds(name) { return Registry.kind(name) === "group" || name === "drawer"; }
    // A gap, divider or group, which is gone once it is off the bars.
    function made(name) { return name.includes(":") && Registry.kind(name) !== "own"; }
    // Widgets that can be in a group: all but those that take whatever room is left.
    function joins(name) { return name !== "wallpaper" && widgets.includes(name); }
    function members(group) { const list = extras[group]?.items ?? (group === "drawer" ? ["tray"] : null); return Array.isArray(list) ? [...new Set(list)].filter(n => joins(n) && n !== group) : []; }
    // What is in a place: a bar, a group, the drawer, or "" for put away.
    function list(place) { return place === "top" ? top : place === "rail" ? rail : place === "" ? away : members(place); }
    function bar(place) { return place === "top" || place === "rail" ? place : place === "" ? "" : bar(root.place(place)); }
    // Where a widget is. It can be on both bars, and then this is the first.
    function place(name) { return top.includes(name) ? "top" : rail.includes(name) ? "rail" : holders.find(g => members(g).includes(name)) ?? ""; }
    readonly property var away: widgets.filter(n => n !== "wallpaper" && place(n) === "")
    // What you can add as often as you like, and the opening onto the wallpaper once for each bar.
    readonly property var adds: ["group", "line", "gap"].concat(top.includes("wallpaper") && rail.includes("wallpaper") ? [] : ["wallpaper"])
    readonly property var stay: ["menu", "workspaces"]
    function fills(name) { return name === "wallpaper" || (Registry.kind(name) === "gap" && Widgets.get(name, "size") === "fill"); }
    function where(place) { return place === "top" ? "On the horizontal bar" : place === "rail" ? "On the vertical bar" : place === "" ? "Put away" : place === "drawer" ? "In the drawer" : "In " + Widgets.title(place); }

    // Can this go there?
    function takes(place, name, from) {
        if (place === "top" || place === "rail") return Registry.kind(name) in Registry.items && (from === place || !list(place).includes(name));
        return holders.includes(place) && joins(name) && name !== place && (from === place || !members(place).includes(name));
    }
    function fresh(kind) { const used = everywhere.concat(Object.keys(extras)).filter(n => n.startsWith(kind + ":")).map(n => Number(n.split(":")[1]) || 0); return kind + ":" + (Math.max(0, ...used) + 1); }

    // From one place to another, "" being put away. at: how many are before it there. Gives back its name, or "" if it cannot.
    function move(name, from, to, at) {
        const kind = Registry.kind(name), making = Registry.items[kind]?.made && name === kind;
        if (name === "own") return "";
        if (!(kind in Registry.items) || (to !== "" && !takes(to, name, from)) || (to === "" && (stay.includes(name) || from === ""))) return "";
        const lists = { top: [...top], rail: [...rail] }, next = JSON.parse(JSON.stringify(extras)), id = making ? fresh(kind) : name;
        const open = place => { if (place in lists) return lists[place]; next[place] = Object.assign({}, next[place], { items: [...members(place)] }); return next[place].items; };
        // It may still be in the drawer, which was put away with what is in it.
        if (from === "" && !drawer && members("drawer").includes(name)) open("drawer").splice(members("drawer").indexOf(name), 1);
        if (from !== "") {
            const list = open(from), here = list.indexOf(name);
            if (here < 0) return "";
            // Without its group, they stay where it was.
            list.splice(here, 1, ...(to === "" && kind === "group" ? members(name).filter(n => !list.includes(n)) : []));
            if (to === "" && made(name)) delete next[name];
        }
        if (to !== "") { const list = open(to); list.splice(Math.max(0, Math.min(list.length, at ?? list.length)), 0, id); }
        return Config.setAll(own(screen) ? [["bar.screens", Object.assign({}, Config.bar.screens, { [screen]: Object.assign({}, Config.bar.screens[screen], lists) })], ["bar.extras", next]]
            : [["bar.top", lists.top], ["bar.rail", lists.rail], ["bar.extras", next]]) ? id : "";
    }
    function shift(name, place, by) {
        const list = root.list(place), now = list.indexOf(name), next = now + by;
        return now >= 0 && next >= 0 && next < list.length && move(name, place, place, next) !== "";
    }
    // Out of a group, to just after it on the bar.
    function out(name, group) { const on = bar(group); const at = list(on).indexOf(group) < 0 ? list(on).indexOf(place(group)) : list(on).indexOf(group); return takes(on, name, group) ? move(name, group, on, at + 1) : move(name, group, "", 0); }

    // ---- Bars of its own for a screen
    // The same bars again, whose groups, gaps and dividers are its own too.
    function copied(from, extras) {
        const names = {}, used = new Set(everywhere.concat(Object.keys(extras)));
        const again = list => list.map(n => {
            if (!made(n)) return n;
            if (!names[n]) { let i = 1; while (used.has(Registry.kind(n) + ":" + i)) i++; names[n] = Registry.kind(n) + ":" + i; used.add(names[n]); if (extras[n]) extras[names[n]] = JSON.parse(JSON.stringify(extras[n])); }
            return names[n];
        });
        return Object.assign({}, Config.bar.screens[from], { top: again(on(from, "top")), rail: again(on(from, "rail")) });
    }
    // What was only on that screen goes with it.
    function dropped(screen, extras) { const mine = Config.bar.screens[screen]; for (const n of (mine?.top ?? []).concat(mine?.rail ?? [])) if (made(n)) delete extras[n]; }
    function separate(screen, yes) {
        if (!screen || own(screen) === yes) return false;
        const all = Object.assign({}, Config.bar.screens), next = JSON.parse(JSON.stringify(extras));
        if (yes) all[screen] = copied(screen, next); else { dropped(screen, next); delete all[screen]; }
        return Config.setAll([["bar.screens", all], ["bar.extras", next]]);
    }
    function copy(from, to) {
        if (!from || !to || from === to) return false;
        const next = JSON.parse(JSON.stringify(extras)), mine = copied(from, next);
        dropped(to, next);
        return Config.setAll([["bar.screens", Object.assign({}, Config.bar.screens, { [to]: mine })], ["bar.extras", next]]);
    }
    function resize(screen, key, value) {
        if (!own(screen)) return Config.set("bar." + key, value);
        return Config.set("bar.screens", Object.assign({}, Config.bar.screens, { [screen]: Object.assign({}, Config.bar.screens[screen], { [key]: value }) }), screen + key);
    }

    // ---- Hidden until you point at the edge. They stay while something that sits beside them is up.
    readonly property bool hides: Config.bar.hide === "point"
    function needed(screen) { return !hides || (Popouts.current !== "" && Popouts.screen === screen) || (Settings.open && Settings.screen === screen) || (Launcher.open && Launcher.screen === screen) || (Clipboard.open && Clipboard.screen === screen) || (Overview.open && Overview.screen === screen); }

    // How long each thing on a bar is. Those with -1 fill what is left, evenly; between two of them the rest sits in
    // the middle of the bar when it can.
    function share(total, longs) {
        const fills = longs.filter(l => l < 0).length, sum = list => list.reduce((a, l) => a + Math.max(0, l), 0), spare = Math.max(0, total - sum(longs));
        if (fills !== 2) return longs.map(l => l < 0 ? spare / fills : l);
        const a = longs.indexOf(-1), b = longs.lastIndexOf(-1), before = sum(longs.slice(0, a)), between = sum(longs.slice(a, b));
        const first = Math.round(Math.max(0, Math.min(spare, (total - between) / 2 - before)));
        return longs.map((l, i) => i === a ? first : i === b ? spare - first : l);
    }
    // The same for a real bar: { size: { name: length }, fit: how much smaller all of it has to be }.
    // natural: how long each is in the look you chose. With that, those with an icon use it when there is no room, the last ones first.
    function tighten(names, natural, total, grown) {
        const out = {};
        if (Config.bar.full !== "short") return out;
        let used = names.reduce((a, n) => a + (natural[n] ?? 0) * grown, 0);
        for (const n of [...names].reverse()) if (used > total && (natural[n] ?? 0) > 46 && Widgets.about(n)?.looks?.some(l => l[0] === "icon")) { out[n] = true; used -= (natural[n] - 42) * grown; }
        return out;
    }
    function measure(names, slots, total, grown) {
        const found = {};
        for (let i = 0; i < slots.count; i++) { const s = slots.itemAt(i); if (s) found[s.modelData] = s.item; }
        const longs = names.map(n => { const i = found[n]; return !i?.there ? 0 : i.stretch ? -1 : i.long * grown; });
        const used = longs.reduce((a, l) => a + Math.max(0, l), 0), fit = used > total ? total / used : 1, out = {};
        share(total, longs.map(l => l > 0 ? l * fit : l)).forEach((l, i) => out[names[i]] = l);
        return { size: out, fit: fit, filled: longs.includes(-1) };
    }
}
