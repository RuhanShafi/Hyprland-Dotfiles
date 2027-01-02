import QtQuick
import qs.config
import qs.services

// Where every piece of a lock screen goes on a screen of this size, and the frame that swells around them.
// Draws nothing. Everything it gives is in pixels of this screen.
Item {
    id: root
    property string which: "lock"      // or "standby"
    property string output: ""
    property var spots: ({})           // Sides.spots: where the bar drew its menu and bell
    property real scaled: 1            // of those, when this is not as tall as the screen
    property var sizes: ({})           // pieces that are not as big as Pieces says: { events: [308, 120] }
    property var missing: []           // with nothing to show now
    property var grid: null            // how light the picture is, from scripts/lockscreen.py
    property var picture: null
    property var held: null            // while you arrange them: { hour: { x, y, size } }

    readonly property bool far: Sides.of(output, "rail") === "right"
    readonly property real grown: Sides.deep(output, "rail") / 48
    readonly property int edge: 24
    readonly property string layout: JSON.stringify([Config.lock.layout, Config.standby.layout, Config.standby.sync])

    // How big one is before its own size.
    function natural(id, options) {
        const p = Pieces.byId[id], given = sizes[id] ?? [p.wide, p.tall];
        if (id === "song") return [Math.max(300, width - Math.max(660, (width - 616) / 2) - 748), given[1]];
        // The notifications leave room for the switches above them.
        const above = Pieces.options(which, "switches"), up = !above.hide && !above.at && !missing.includes("switches");
        if (id === "cards") return [given[0], Math.min(height, options.tall || height - 124 - (up ? 186 : 76))];
        return given;
    }
    // Where it is until you move it, from the left.
    function first(id, w, h) {
        const pass = Math.max(660, (width - 616) / 2), top = Power.present ? 159 : 122;
        const place = spots[output] && Sides.on(output, "rail") ? spots[output] : {}, menu = (place.menu?.y ?? 0) * scaled, bell = place.notifications ? place.notifications.y * scaled : height - 54 * grown;
        switch (id) {
        case "hour": return [96, 46];
        case "minute": return [width - 60 - w, height - 126 - h];
        case "ruler": return [(width - w) / 2, edge];
        case "date": return [width - 52 - w, 46];
        case "weather": return [width - 52 - w, 88];
        case "battery": return [width - 52 - w, 122];
        case "events": return [width - 52 - w, top];
        case "work": return [92, height - 54 - h];
        case "sign": return [92, height - 16 - h];
        case "gate": return [pass, height - 14 - h];
        // The left and the right, between the digits and what is in the corners.
        case "media": return [96, 420];
        case "stats": return [96, 606];
        case "timer": return [width - 60 - w, 430];
        case "switches": return [pass + 8, 74];
        case "song": return [width - 24 - w, height - 12 - h];
        case "cards": return [pass + 8, height - 124 - h];
        case "menu": return [0, menu];
        case "bell": return [0, bell];
        }
        // The readings have the longest stretch the other two leave free.
        const low = Math.min(menu, bell), high = Math.max(menu, bell), one = 54 * grown;
        const room = [[0, low], [low + one, high], [high + one, height]].sort((a, b) => b[1] - b[0] - (a[1] - a[0]))[0];
        return [0, Math.round(room[0] + (room[1] - room[0]) * 0.42 - h / 2)];
    }
    readonly property var rects: {
        layout; const out = {};
        for (const p of Pieces.list(which)) {
            const o = Pieces.options(which, p.id), here = held?.[p.id] ?? null, k = (here?.size ?? o.size) / 100 * (p.bar ? grown : 1);
            const [nw, nh] = natural(p.id, o), w = nw * k, h = nh * k;
            let x, y;
            if (here) { x = here.x; y = here.y; }
            else {
                const at = o.at;
                [x, y] = at ? [at[0] * (width - w) + at[2], at[1] * (height - h) + at[3]] : first(p.id, w, h);
                if (far) x = width - x - w;
            }
            x = Math.round(Math.max(0, Math.min(width - w, x))); y = Math.round(Math.max(0, Math.min(height - h, y)));
            out[p.id] = { x: x, y: y, w: w, h: h, k: k, wide: nw, tall: nh, on: !o.hide && !missing.includes(p.id), hide: o.hide, plate: o.plate, colour: o.colour, down: o.down, right: x + w / 2 > width / 2 };
        }
        return out;
    }
    // The other way round: what to save for one that was put at x, y.
    function spot(id, x, y, w, h) {
        if (far) x = width - x - w;
        const side = (at, size, whole) => { const middle = at + size / 2; return middle < whole / 3 ? 0 : middle > whole * 2 / 3 ? 1 : 0.5; };
        const a = side(x, w, width), b = side(y, h, height);
        return [a, b, Math.round(x - a * (width - w)), Math.round(y - b * (height - h))];
    }

    // How a piece without a frame stands out on the picture: { dark, shade }.
    function look(id) {
        const r = rects[id];
        if (!r || r.colour === "light" || r.colour === "picture") return { dark: false, shade: 0.7 };
        if (r.colour === "dark") return { dark: true, shade: 0.7 };
        if (r.plate) return { dark: false, shade: 0 };
        // On a piece of frame that belongs to another one.
        const under = plates.find(p => r.x >= p.a && r.y >= p.b && r.x + r.w <= p.c && r.y + r.h <= p.d);
        if (under) return { dark: under.light, shade: 0 };
        if (!grid?.light) return picture?.[id] ?? { dark: false, shade: 0.7 };
        const wide = grid.wide, tall = grid.light.length / wide, from = (v, n) => Math.max(0, Math.min(n - 1, Math.floor(v)));
        let light = 0, dark = 0, n = 0;
        for (let j = from(r.y / height * tall, tall); j <= from((r.y + r.h - 1) / height * tall, tall); j++)
            for (let i = from(r.x / width * wide, wide); i <= from((r.x + r.w - 1) / width * wide, wide); i++) { light += grid.light[j * wide + i]; dark += grid.dark[j * wide + i]; n++; }
        light /= n; dark /= n;
        return { dark: light > dark + 12, shade: Math.min(1, 0.55 + Math.min(light, dark) / 110) };
    }

    // ---- The frame. What is near an edge grows out of it, and neighbours share one piece of it.
    readonly property int reach: 72
    function around(id) {
        const r = rects[id];
        if (!r?.on || !r.plate) return null;
        const [px, py] = Pieces.byId[id].pad, near = (v, to) => Math.abs(v - to) < reach;
        let a = r.x - px, b = r.y - py, c = r.x + r.w + px, d = r.y + r.h + py;
        if (a < reach) a = 0; if (b < reach) b = 0; if (c > width - reach) c = width; if (d > height - reach) d = height;
        // What the bar has keeps to the side, also in a corner.
        const side = Pieces.byId[id].bar === true && (a === 0) !== (c === width);
        if (side) { b = r.y - py; d = r.y + r.h + py; }
        return { a: a, b: b, c: c, d: d, light: r.colour === "dark", side: side };
    }
    function joined(list) {
        const out = list.slice();
        for (let again = true; again;) {
            again = false;
            for (let i = 0; i < out.length && !again; i++) for (let j = i + 1; j < out.length && !again; j++) {
                const p = out[i], q = out[j], w = Math.min(p.c, q.c) - Math.max(p.a, q.a), h = Math.min(p.d, q.d) - Math.max(p.b, q.b);
                if (w < 0 || h < 0 || p.light !== q.light) continue;
                const size = r => (r.c - r.a) * (r.d - r.b), all = { a: Math.min(p.a, q.a), b: Math.min(p.b, q.b), c: Math.max(p.c, q.c), d: Math.max(p.d, q.d), light: p.light, side: p.side && q.side };
                if (size(all) > 1.12 * (size(p) + size(q) - w * h)) continue;
                out.splice(j, 1); out[i] = all; again = true;
            }
        }
        return out;
    }
    readonly property var plates: joined(Object.keys(rects).filter(id => id !== "song").map(around).filter(p => p))
    readonly property var songPlate: { const r = rects.song; return r ? around("song") : null; }
    // Its outline: flares into an edge it is on, and has its corners cut elsewhere.
    function outline(p) {
        const left = p.a <= 0, top = !p.side && p.b <= 0, right = p.c >= width, bottom = !p.side && p.d >= height, flat = top || bottom;
        const deep = top && bottom ? 0 : flat ? p.d - p.b - edge : p.c - p.a - edge, corner = flat && (left || right);
        const flare = Math.max(0, Math.min(corner ? 44 : 84, deep)), cut = flat || left || right ? Math.max(0, Math.min(44, deep - flare)) : Math.min(24, (p.d - p.b) / 4);
        // Each as if it were the top left one, from the side to the top.
        const one = (x, y, sx, sy, th, tv) => (th && tv ? [[0, 0]] : th ? [[0, edge + flare], [-flare, edge], [-flare, 0]] : tv ? (flat ? [[0, 0]] : [[0, -flare], [edge, -flare], [edge + flare, 0]]) : [[0, cut], [cut, 0]]).map(q => Qt.point(x + sx * q[0], y + sy * q[1]));
        return [].concat(one(p.a, p.b, 1, 1, top, left), one(p.c, p.b, -1, 1, top, right).reverse(), one(p.c, p.d, -1, -1, bottom, right), one(p.a, p.d, 1, -1, bottom, left).reverse());
    }
    // What lies along the bottom, for the debris: [from, to, how high], the three widest.
    readonly property var floors: plates.concat(songPlate ? [songPlate] : []).filter(p => p.d >= height && p.b > 0 && !p.side).sort((p, q) => q.c - q.a - (p.c - p.a)).slice(0, 3).map(p => [p.a + (p.a > 0 ? 16 : 0), p.c - (p.c < width ? 16 : 0), height - p.b])
}
