pragma Singleton
import QtQuick
import Quickshell
import qs.config

// What is on the lock screen and on Standby, and how you arranged it. modules/lock/Places.qml works out where
// that is on a screen. Saved in lock.layout and standby.layout, only what differs from here:
//   { hour: { at: [0, 0, 96, 46], size: 120, hide: true, plate: true, colour: "dark" } }
// at: the nearest edges (0 left or top, 0.5 middle, 1 right or bottom), and how far the same edge of the piece is
// from them. All of it is for a vertical bar on the left, and turns over when that is on the right.
// Both processes use this, so it must not touch the Lock service.
Singleton {
    id: root
    // pad: how far the frame reaches around it. plain: no colour of its own to choose. bar: sits where the bar has it.
    // off: hidden on that one until you show it, as anyone passing could press it there.
    readonly property var all: [
        { id: "hour", title: "Hour", wide: 560, tall: 344, pad: [20, 20] },
        { id: "minute", title: "Minute", wide: 560, tall: 344, pad: [20, 20] },
        { id: "ruler", title: "Minute marks", wide: 604, tall: 30, pad: [28, 14] },
        { id: "date", title: "Date", wide: 308, tall: 30, pad: [36, 36], plate: true },
        { id: "weather", title: "Weather", wide: 308, tall: 22, pad: [36, 36], plate: true },
        { id: "battery", title: "Battery", wide: 308, tall: 22, pad: [36, 36], plate: true },
        { id: "events", title: "Events", wide: 308, tall: 60, pad: [36, 36], plate: true },
        { id: "work", title: "Year of work", wide: 520, tall: 126, pad: [28, 40], plate: true },
        { id: "sign", title: "Name", wide: 262, tall: 16, pad: [28, 16], plate: true },
        { id: "gate", title: "Password", other: "Buttons", wide: 616, tall: 84, pad: [28, 10], plate: true, plain: true },
        { id: "song", title: "Now playing", wide: 520, tall: 44, pad: [64, 12], plate: true },
        { id: "media", title: "Media controls", wide: 480, tall: 150, pad: [28, 20], plate: true },
        { id: "stats", title: "System readings", wide: 480, tall: 148, pad: [28, 20], plate: true },
        { id: "timer", title: "Focus timer", wide: 480, tall: 150, pad: [28, 20], plate: true },
        { id: "switches", title: "Quick switches", wide: 600, tall: 76, pad: [28, 16], plate: true, plain: true, off: "lock" },
        { id: "cards", title: "Notifications", wide: 600, tall: 880, pad: [16, 16], plain: true, only: "standby" },
        { id: "menu", title: "Menu", wide: 48, tall: 54, pad: [16, 10], plate: true, plain: true, bar: true },
        { id: "readings", title: "Readings", wide: 48, tall: 138, pad: [16, 10], plate: true, bar: true },
        { id: "bell", title: "Bell", wide: 48, tall: 54, pad: [16, 10], plate: true, plain: true, bar: true }
    ]
    readonly property var byId: { const out = {}; for (const p of all) out[p.id] = p; return out; }
    function list(which) { return all.filter(p => (!p.only || p.only === which) && (p.id !== "battery" || Power.present)); }
    function title(which, id) { const p = byId[id]; return (which === "standby" && p.other) || p.title; }
    // You could not unlock without the one, and could not tell them apart without the other.
    function stays(which, id) { return id === (which === "standby" ? "sign" : "gate"); }

    // Standby has the lock screen's arrangement, unless each has its own. Only Standby has notifications.
    readonly property bool same: Config.standby.sync
    function store(which, id) { return which === "standby" && (!same || id === "cards") ? "standby" : "lock"; }
    function kept(where) { return Config[where].layout; }
    function hides(which, id) { return byId[id].off === which; }
    function options(which, id) {
        const p = byId[id], mine = kept(store(which, id))[id] ?? {}, size = Number(mine.size);
        return {
            at: Array.isArray(mine.at) && mine.at.length === 4 && mine.at.every(n => typeof n === "number" && isFinite(n)) ? mine.at : null,
            size: size >= 30 && size <= 300 ? size : 100,
            hide: (typeof mine.hide === "boolean" ? mine.hide : hides(which, id)) && !stays(which, id),
            plate: typeof mine.plate === "boolean" ? mine.plate : p.plate === true,
            colour: ["light", "dark", "picture"].includes(mine.colour) ? mine.colour : "auto",
            tall: mine.tall >= 150 && mine.tall <= 2000 ? mine.tall : 0,
            down: mine.down === true
        };
    }
    // Changes some of one. undefined puts that back.
    function change(which, id, what) { return changeAll(which, { [id]: what }, id + Object.keys(what)); }
    // Several at once: { hour: { size: 120 }, ... }. step: see Config.setAll.
    function changeAll(which, list, step) {
        const next = {};
        for (const id in list) {
            const where = store(which, id), all = next[where] = next[where] ?? JSON.parse(JSON.stringify(kept(where)));
            const mine = Object.assign({}, all[id], list[id]), plain = { size: 100, hide: byId[id].off ? null : false, plate: byId[id].plate === true, colour: "auto", down: false };
            for (const key in mine) if (mine[key] === undefined || mine[key] === plain[key]) delete mine[key];
            if (Object.keys(mine).length > 0) all[id] = mine; else delete all[id];
        }
        return Config.setAll(Object.keys(next).map(where => [where + ".layout", next[where]]), step);
    }
    function changed(which, id) { return kept(store(which, id))[id] !== undefined; }
    function restore(which, ids) { const next = {}; for (const id of ids) { const where = store(which, id); next[where] = next[where] ?? Object.assign({}, kept(where)); delete next[where][id]; } return Config.setAll(Object.keys(next).map(where => [where + ".layout", next[where]]), ""); }
    function restoreAll(which) { return Config.setAll(which === "standby" && !same ? [["standby.layout", {}]] : which === "standby" ? [["lock.layout", {}], ["standby.layout", without(kept("standby"))]] : [["lock.layout", {}]]); }
    function without(layout) { const out = Object.assign({}, layout); delete out.cards; return out; }
    function any(which) { return list(which).some(p => changed(which, p.id)); }
    // One takes over the other's.
    function copy(to) { const own = kept("standby"), cards = own.cards ? { cards: own.cards } : {}; return Config.set(to + ".layout", to === "standby" ? Object.assign({}, kept("lock"), cards) : without(own)); }
    // The first time they part, Standby starts from what it looked like until then.
    function part() { const own = kept("standby"); return Config.setAll([["standby.sync", false]].concat(Object.keys(without(own)).length === 0 ? [["standby.layout", Object.assign({}, kept("lock"), own)]] : [])); }
    function join() { return Config.set("standby.sync", true); }
}
