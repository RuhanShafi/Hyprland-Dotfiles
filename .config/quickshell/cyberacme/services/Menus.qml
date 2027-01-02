pragma Singleton
import QtQuick
import Quickshell
import qs.config

// The sections of every submenu, and how you arranged them. modules/popouts/Sections.qml lays them out. Saved in
// menus.NAME, only what differs from here:
//   { cols: [["month", "date"], ["agenda"]], away: ["timer"], size: { month: "wide" }, set: { month: { start: 0 } } }
Singleton {
    id: root
    readonly property var spans: ({ small: 2, half: 3, wide: 4, full: 6 })
    readonly property var sizes: [["Small", "small"], ["Half", "half"], ["Wide", "wide"], ["Full", "full"]]

    // width: of the submenu. With two columns each is as wide as its sections ask with `col`, and at least `least`.
    // Sections: min, the narrowest it works. top, head and foot: space above it, above it when it is first, and below
    // it when it is last. rule: a line that far above it. plate: on a lighter ground. bleed: right to the edges.
    // grow: takes what is left. start: has the keyboard first. off: put away until you want it.
    readonly property var all: ({
        system: { title: "System", icon: "app-terminal", width: 740, cols: [["cpu", "memory", "heat", "storage", "apps", "btop"]], parts: {
            cpu: { title: "Processor", top: 30, rule: 15 },
            memory: { title: "Memory", top: 31, rule: 16 },
            heat: { title: "Heat and fan", top: 32, rule: 18 },
            storage: { title: "Storage", top: 30, rule: 16 },
            apps: { title: "Busiest apps", top: 16, plate: true, pad: 13, min: 330, options: [{ key: "rows", value: 4, choices: [["3 apps", 3], ["4 apps", 4], ["6 apps", 6], ["8 apps", 8]] }] },
            btop: { title: "Open btop", top: 0, bleed: true }
        } },
        network: { title: "Network", icon: "wifi", width: 600, cols: [["name", "traffic", "wifi", "switches", "details", "edit"]], parts: {
            name: { title: "Connection", head: 22 },
            traffic: { title: "Last minute", top: 16 },
            wifi: { title: "Wi-Fi", top: 21, rule: 12, min: 300, start: true, options: [{ key: "rows", value: 5, choices: [["3 networks", 3], ["5 networks", 5], ["8 networks", 8]] }] },
            switches: { title: "Switches", top: 26, rule: 14, min: 200 },
            details: { title: "Speed and addresses", top: 18 },
            edit: { title: "Edit connections", top: 14, bleed: true }
        } },
        weather: { title: "Weather", icon: "cloud", width: 700, cols: [["now", "hours", "rain", "days", "facts", "city"]], parts: {
            now: { title: "Now", head: 30, top: 24 },
            hours: { title: "Next 24 hours", top: 45, min: 300 },
            rain: { title: "Chance of rain", top: 14, min: 300 },
            days: { title: "Three days", top: 14 },
            facts: { title: "Wind and sun", top: 22 },
            city: { title: "City", top: 32, rule: 14, foot: 16, min: 300 }
        } },
        calendar: { title: "Calendar", icon: "calendar", width: 636, least: 420, cols: [["date", "month", "timer", "sync"], ["agenda"]], parts: {
            date: { title: "Date", head: 8, top: 12 },
            month: { title: "Month", top: 21, min: 300, col: 636, options: [{ key: "start", value: 1, choices: [["Starts Monday", 1], ["Starts Sunday", 0]] }, { key: "weeks", value: true, choices: [["Week numbers", true], ["No week numbers", false]] }] },
            timer: { title: "Timer", top: 22, plate: true, pad: 16 },
            sync: { title: "Time and sync", top: 15, foot: 11 },
            agenda: { title: "Events", grow: true, min: 300, foot: 20 },
            clock: { title: "Clock", off: true },
            next: { title: "Next events", off: true },
            places: { title: "Other places", off: true, options: [{ key: "places", value: "London, New York, Tokyo", hint: "Cities, with commas" }] },
            weather: { title: "Weather today", off: true },
            notes: { title: "Notes", off: true }
        } },
        music: { title: "Music", icon: "music", width: 640, cols: [["song", "position", "players", "volume"]], parts: {
            song: { title: "Now playing", head: 0, top: 12, bleed: true, start: true },
            position: { title: "Position", top: 18 },
            players: { title: "Players", top: 12, plate: true, pad: 12 },
            volume: { title: "Volume", top: 28, foot: 20 }
        } },
        volume: { title: "Volume", icon: "volume", width: 640, cols: [["level", "outputs", "apps", "microphone", "more"]], parts: {
            level: { title: "Volume", head: 18 },
            outputs: { title: "Play through", top: 11 },
            apps: { title: "Apps", min: 300 },
            microphone: { title: "Microphone", top: 16, plate: true, pad: 18 },
            more: { title: "All sound settings", top: 0, bleed: true }
        } },
        servers: { title: "Servers", icon: "server", width: 1060, least: 440, tall: 666, cols: [["list"], ["details", "log"]], parts: {
            list: { title: "List", grow: true, min: 300, foot: 20 },
            details: { title: "Details", head: 25, grow: true, min: 560, col: 620, foot: 32 },
            log: { title: "Log", top: 16, grow: true, min: 300, foot: 32 }
        } },
        battery: { title: "Battery", icon: "battery", width: 640, cols: [["charge", "history", "mode", "limit", "health", "power"]], parts: {
            charge: { title: "Charge", head: 26 },
            history: { title: "History", top: 16 },
            mode: { title: "Power mode", top: 14 },
            limit: { title: "Stop at 80%", top: 26 },
            health: { title: "Health", top: 22, plate: true, pad: 16 },
            power: { title: "Power options", top: 8, bleed: true, foot: 6 }
        } },
        bluetooth: { title: "Bluetooth", icon: "bluetooth", width: 560, cols: [["switch", "connected", "known", "fresh", "manager"]], parts: {
            switch: { title: "Switch", head: 28, start: true, min: 200 },
            connected: { title: "Connected", top: 18, min: 200 },
            known: { title: "My devices", top: 14, min: 250 },
            fresh: { title: "New devices", top: 17, rule: 9, min: 250 },
            manager: { title: "Bluetooth manager", top: 8 }
        } },
        notifications: { title: "Notifications", icon: "bell", width: 600, cols: [["count", "silence", "awake", "list", "rules", "power"]], parts: {
            count: { title: "How many", head: 20, start: true },
            silence: { title: "Silence", top: 16, plate: true, min: 190 },
            awake: { title: "Keep awake", plate: true, pad: 11 },
            list: { title: "Notifications", top: 8, min: 380 },
            rules: { title: "Rules for each app", top: 9, bleed: true, size: "half" },
            power: { title: "Power options", top: 9, bleed: true, size: "half" }
        } }
    })
    function has(name, id) { return all[name]?.parts[id] !== undefined; }

    // ---- How each is arranged now: { cols, away, size }. Nonsense in the file is skipped, and a section that is new
    // in a later version turns up where it belongs.
    readonly property var shapes: {
        const out = {};
        for (const name in all) out[name] = shape(name, Config.menus[name]);
        return out;
    }
    function shape(name, mine) {
        const about = all[name], ids = Object.keys(about.parts), seen = {}, take = list => (Array.isArray(list) ? list : []).filter(id => ids.includes(id) && !seen[id] && (seen[id] = true));
        const away = take(mine.away), cols = about.cols.map((list, c) => take(Array.isArray(mine.cols) ? mine.cols[c] : list));
        for (const id of ids) {
            if (seen[id]) continue;
            const c = about.cols.findIndex(list => list.includes(id));
            if (c < 0) { away.push(id); continue; }
            const before = about.cols[c].slice(0, about.cols[c].indexOf(id)).reverse().find(b => cols[c].includes(b));
            cols[c].splice(before ? cols[c].indexOf(before) + 1 : 0, 0, id);
        }
        const size = {};
        for (const id of ids) size[id] = spans[mine.size?.[id]] ? mine.size[id] : about.parts[id].size ?? "full";
        return { cols: cols, away: ids.filter(id => away.includes(id)), size: size };
    }
    function normal(name) { return shape(name, {}); }
    function keep(name, next) {
        const usual = normal(name), mine = {}, size = {};
        if (!Config.same(next.cols, usual.cols)) mine.cols = next.cols;
        if (!Config.same(next.away, usual.away)) mine.away = next.away;
        for (const id in next.size) if (next.size[id] !== usual.size[id]) size[id] = next.size[id];
        if (Object.keys(size).length > 0) mine.size = size;
        const set = next.set ?? Config.menus[name].set;
        if (set && Object.keys(set).length > 0) mine.set = set;
        return Config.set("menus." + name, mine, "");
    }
    // Columns without one of them, and with it in front of another, or at the end.
    function without(cols, id) { return cols.map(list => list.filter(i => i !== id)); }
    function placed(cols, id, col, before) {
        const out = without(cols, id), at = out[col].indexOf(before);
        out[col].splice(at < 0 ? out[col].length : at, 0, id);
        return out;
    }
    function arrange(name, cols, size) { const s = shapes[name], on = [].concat(...cols); return keep(name, { cols: cols, away: s.away.filter(id => !on.includes(id)), size: Object.assign({}, s.size, size) }); }
    function putAway(name, id) { const s = shapes[name]; return has(name, id) && !s.away.includes(id) && keep(name, { cols: without(s.cols, id), away: [...s.away, id], size: s.size }); }
    // Back where it usually is, or above the links at the bottom.
    function bringBack(name, id) {
        const s = shapes[name], about = all[name];
        if (!has(name, id) || !s.away.includes(id)) return false;
        const c = Math.max(0, about.cols.findIndex(list => list.includes(id))), usual = about.cols[c], at = usual.indexOf(id);
        const next = at < 0 ? s.cols[c].find((n, i) => s.cols[c].slice(i).every(m => about.parts[m].bleed && !about.parts[m].start)) : usual.slice(at + 1).find(n => s.cols[c].includes(n));
        return arrange(name, placed(s.cols, id, c, next));
    }
    function resize(name, id, size) { const s = shapes[name]; return has(name, id) && spans[size] !== undefined && keep(name, { cols: s.cols, away: s.away, size: Object.assign({}, s.size, { [id]: size }) }); }
    function shift(name, id, by) {
        const s = shapes[name], c = s.cols.findIndex(list => list.includes(id));
        if (c < 0) return false;
        const at = s.cols[c].indexOf(id), list = s.cols[c].slice(), to = at + by;
        if (to >= 0 && to < list.length) { list.splice(at, 1); list.splice(to, 0, id); return arrange(name, s.cols.map((l, i) => i === c ? list : l)); }
        // Past the end goes on in the next column.
        const other = c + by;
        return other >= 0 && other < s.cols.length && arrange(name, placed(s.cols, id, other, by > 0 ? s.cols[other][0] : undefined));
    }

    // ---- What a section can do differently
    function option(name, id, key) { return all[name]?.parts[id]?.options?.find(o => o.key === key) ?? null; }
    function get(name, id, key) {
        const o = option(name, id, key), v = Config.menus[name].set?.[id]?.[key];
        return o.choices ? (o.choices.some(c => c[1] === v) ? v : o.value) : typeof v === "string" ? v : o.value;
    }
    function set(name, id, key, value) {
        const o = option(name, id, key), now = Config.menus[name].set ?? {};
        if (!o || (o.choices ? !o.choices.some(c => c[1] === value) : typeof value !== "string")) return false;
        const mine = Object.assign({}, now[id]), next = Object.assign({}, now);
        if (value === o.value) delete mine[key]; else mine[key] = value;
        if (Object.keys(mine).length > 0) next[id] = mine; else delete next[id];
        return keep(name, Object.assign({}, shapes[name], { set: next }));
    }
    function touched(name) { return !Config.same(Config.menus[name], {}); }
    function reset(name) { return name in all && Config.set("menus." + name, {}, ""); }

    // ---- Arranging one in its own place. The Bars page has the same.
    property string editing: ""
    property int from: 0               // how much there was to undo when it opened
    function edit(name) {
        if (!(name in all)) return false;
        if (Popouts.current !== name && !Popouts.openFrom(name)) return false;
        from = Config.past.length; editing = name;
        return true;
    }
    Connections {
        target: Popouts
        function onCurrentChanged() { if (Popouts.current !== "" && Popouts.current !== root.editing) root.editing = ""; }
        function onLeavingChanged() { if (Popouts.leaving === "" && Popouts.current === "") root.editing = ""; }
    }
}
