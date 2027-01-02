pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Services.UPower
import qs.theme
import qs.config

// What a widget is made of in each look but its first, which it draws itself on the bar it was made for. modules/bar/Drawn.qml puts the parts in a row or a column.
// k: what it is. g a symbol, t a reading, s quiet words, d a big reading, b blocks, h a graph, c the album cover.
// r words on their side for the vertical bar (soft: quiet ones), y a battery. tint: a colour of its own.
// v: its value, n: how many blocks, max: the most room words get, run: what a click on that part does.
Singleton {
    id: root
    // moved: it is on the other bar than its own drawing is for. tall: on the vertical bar.
    function drawn(name, look, moved) { return Registry.kind(name) === "own" || name in makers && look !== "" && (moved || look !== Widgets.all[name].looks[0][0]); }
    function parts(name, look, moved, tall) { return !drawn(name, look, moved) ? [] : Registry.kind(name) === "own" ? yours(name, look, tall) : makers[name](look, tall); }
    // One you made. pointed: with its second line.
    function yours(name, look, tall) {
        const sign = { k: "g", v: Widgets.get(name, "icon") }, text = Own.shown(name), says = { k: tall && text.length > 6 ? "r" : "t", v: text, max: 220 };
        if (look === "icon") return [sign];
        if (look === "blocks") return [sign, { k: "b", v: Own.share(name), n: 10 }, says];
        if (look === "graph") { const full = Number(Widgets.get(name, "full")) || 100; return [sign, { k: "h", v: Own.of(name).past.map(v => v / full) }, says]; }
        return [sign, says];
    }

    readonly property string battery: Power.charging ? "charging" : "battery"
    readonly property string network: !Network.online ? "wifi-off" : Network.isWired ? "ethernet" : "wifi"
    readonly property string left: {
        const d = Power.device, s = !d ? 0 : Power.charging ? d.timeToFull : Power.plugged ? 0 : d.timeToEmpty;
        return s > 0 ? Math.floor(s / 3600) + ":" + String(Math.floor(s / 60) % 60).padStart(2, "0") : Power.percent + "%";
    }
    readonly property string output: Audio.sink?.nickname || Audio.sink?.description || ""
    readonly property bool ears: /bluez|head(set|phone)/i.test((Audio.sink?.name ?? "") + output)
    function kept(list) { return list.filter(p => p); }

    // The clock on the vertical bar: hours over minutes.
    function standing(look) {
        const now = Widgets.now, twelve = Widgets.get("clock", "hours") === 12, hours = now.getHours() + now.getMinutes() / 60, two = n => String(n).padStart(2, "0");
        const time = kept([{ k: "d", v: twelve ? String(now.getHours() % 12 || 12) : two(now.getHours()) }, { k: "d", v: two(now.getMinutes()) }, Widgets.get("clock", "seconds") ? { k: "t", v: two(now.getSeconds()) } : null, twelve ? { k: "s", v: now.getHours() < 12 ? "AM" : "PM" } : null]);
        const timer = Focus.active ? { k: "t", v: Focus.text } : null, day = { k: "s", v: Qt.formatDateTime(now, "ddd d") };
        if (look === "places") return kept([timer, ...time, { k: "s", v: Elsewhere.lost ? "Unknown" : Elsewhere.place }, { k: "t", v: Elsewhere.time }]);
        if (["full", "next"].includes(look) && Agenda.near) return kept([timer, { k: "r", v: Agenda.next?.title ?? "", max: 120 }, { k: "s", v: Agenda.minutes === 0 ? "now" : Agenda.countdown }, ...time]);
        if (look === "blocks") return kept([timer, ...time, { k: "b", v: hours / 24, n: 12 }]);
        if (look === "week") return kept([timer, { k: "s", v: "Week " + Widgets.week }, day, ...time]);
        return kept([timer, look === "time" ? null : day, ...time]);
    }

    readonly property var makers: ({
        clock: (look, tall) => {
            if (tall) return standing(look);
            const time = { k: "d", v: Widgets.time(Widgets.now) }, day = Qt.formatDateTime(Widgets.now, "ddd d MMM");
            const timer = Focus.active ? { k: "t", v: Focus.text } : null, hours = Widgets.now.getHours() + Widgets.now.getMinutes() / 60;
            if (look === "places") return kept([timer, time, { k: "s", v: Elsewhere.lost ? "Unknown place" : Elsewhere.place, max: 120 }, { k: "t", v: Elsewhere.time }]);
            if (look === "next") return Agenda.near ? kept([timer, { k: "t", v: Agenda.next?.title ?? "", max: 190 }, { k: "s", v: Agenda.minutes === 0 ? "now" : "in " + Agenda.countdown }, time]) : kept([timer, { k: "t", v: day }, time]);
            if (look === "blocks") return kept([timer, time, { k: "b", v: hours / 24, n: 12 }]);
            if (look === "week") return kept([timer, { k: "s", v: "Week " + Widgets.week }, { k: "t", v: day }, time]);
            return kept([timer, time]);
        },
        cpu: (look, tall) => {
            const text = { k: "t", v: Math.round(SystemStats.cpu * 100) + "%" };
            return look === "icon" ? [{ k: "g", v: "app-settings" }] : look === "number" ? [{ k: "g", v: "app-settings" }, text] : look === "graph" ? [{ k: "s", v: "CPU" }, { k: "h", v: SystemStats.cpuHistory }, text] : kept([{ k: "s", v: "CPU" }, { k: "b", v: SystemStats.cpu, n: 10 }]);
        },
        memory: look => {
            const text = { k: "t", v: Widgets.memory };
            return look === "icon" ? [{ k: "g", v: "storage" }] : look === "number" ? [{ k: "g", v: "storage" }, text] : look === "blocks" ? [{ k: "s", v: "Mem" }, { k: "b", v: SystemStats.memory, n: 10 }, text] : [{ k: "s", v: "Mem" }, { k: "h", v: SystemStats.memoryHistory }, text];
        },
        temperature: look => {
            const sign = { k: "g", v: "temperature" };
            return look === "icon" ? [sign] : look === "blocks" ? [sign, { k: "b", v: (SystemStats.degrees - 30) / 70, n: 8 }] : kept([sign, look === "graph" ? { k: "h", v: SystemStats.degreesHistory } : null, { k: "t", v: Widgets.degrees(SystemStats.degrees, Widgets.get("temperature", "unit")) }]);
        },
        network: (look, tall) => {
            const sign = { k: "g", v: network }, vpn = Vpn.on ? { k: "g", v: "vpn" } : null, way = Widgets.get("network", "way");
            if (look === "icon") return kept([sign, vpn]);
            if (!Network.online) return [sign, { k: "t", v: "Offline" }];
            if (look === "name") return kept([sign, vpn, { k: tall ? "r" : "t", v: Network.name, max: 150 }]);
            if (look === "speed" || look === "full") return kept([...(look === "full" ? [sign, vpn, { k: "t", v: Network.isWired ? "LAN" : Network.signal + "%" }] : [vpn]), ...(way !== "up" ? [{ k: "g", v: "download", small: true }, { k: "t", v: Widgets.speed(Network.down), least: 34 }] : []), ...(way !== "down" ? [{ k: "g", v: "upload", small: true }, { k: "t", v: Widgets.speed(Network.up), least: 34 }] : [])]);
            return kept([sign, vpn, { k: "h", v: Network.downHistory }, { k: "t", v: Widgets.speed(Network.down), least: 34 }]);
        },
        music: (look, tall) => {
            const play = { k: "g", v: Media.playing ? "pause" : "play" }, title = { k: "d", v: Media.title || "Nothing playing", max: Widgets.get("music", "length") - 150 };
            if (look === "icon") return [play];
            const long = Widgets.get("music", "length"), up = { k: "r", v: title.v, max: long / 3 }, who = Widgets.get("music", "artist") && Media.artist ? { k: "r", v: Media.artist, max: 110, soft: true } : null;
            if (tall && look === "title") return [play, up];
            if (tall && look === "cover") return kept([{ k: "c", v: Media.cover }, up, who]);
            if (tall && look === "full") return kept([{ k: "c", v: Media.cover }, up, who, Widgets.get("music", "fill") ? { k: "b", v: Media.progress, n: 8 } : null, { k: "s", v: Media.time(Media.position) }]);
            if (look === "title") return [play, title];
            if (look === "cover") return kept([{ k: "c", v: Media.cover }, title, Widgets.get("music", "artist") && Media.artist ? { k: "s", v: Media.artist, max: 130 } : null]);
            return [{ k: "g", v: "previous", run: () => Media.skip(-1) }, Object.assign({ run: () => Media.toggle() }, play), { k: "g", v: "next", run: () => Media.skip(1) }, { k: "b", v: Media.progress, n: 12 }];
        },
        weather: (look, tall) => {
            const sign = { k: "g", v: Weather.icon };
            if (look === "icon") return [sign];
            if (look === "number") return [sign, { k: "t", v: Widgets.weather }];
            if (look === "words") return kept([sign, { k: "t", v: Widgets.weather }, Weather.words ? { k: tall ? "r" : "s", v: Weather.words, max: 170, soft: true } : null]);
            const w = Weather.wet;
            return !w || w.chance < 10 ? [sign, { k: "s", v: "No rain" }] : [{ k: "g", v: "rain" }, { k: "t", v: w.chance + "%" }, { k: "s", v: w.hours <= 0 ? "now" : "at " + w.at }];
        },
        volume: look => {
            const sign = { k: "g", v: Audio.muted ? "volume-muted" : look === "output" && ears ? "headphones" : "volume" }, text = { k: "t", v: Audio.ready ? String(Audio.percent) : "-" };
            return look === "icon" ? [sign] : look === "number" ? [sign, text] : look === "blocks" ? [sign, { k: "b", v: Audio.percent / 100, n: 10 }, text] : [sign, text, { k: "s", v: output }];
        },
        battery: look => {
            if (look === "full") return [{ k: "y", v: Power.level, tint: Power.charging ? Theme.acid : undefined }, { k: "t", v: Power.percent + "%", tint: Power.charging ? Theme.acid : undefined }];
            const sign = { k: "g", v: battery }, text = { k: "t", v: Power.percent + "%" };
            return look === "icon" ? [sign] : look === "number" ? [sign, text] : look === "blocks" ? [{ k: "b", v: Power.level, n: 8 }, text] : [sign, { k: "t", v: left }];
        },
        bluetooth: look => {
            const sign = { k: "g", v: "bluetooth", dim: !BluetoothInfo.on };
            if (look === "full") return kept([sign, BluetoothInfo.connected.length > 0 ? { k: "t", v: String(BluetoothInfo.connected.length) } : null].concat(...(Config.bluetooth.battery ? BluetoothInfo.charged.slice(0, 3) : []).map(d => { const low = d.battery <= 0.15 ? Theme.signal : undefined; return [{ k: "g", v: BluetoothInfo.icon(d), tint: low }, { k: "t", v: Math.round(d.battery * 100) + "%", tint: low }]; })));
            if (look === "icon" || BluetoothInfo.connected.length === 0) return [sign];
            return [].concat(...BluetoothInfo.connected.slice(0, 3).map(d => [{ k: "g", v: BluetoothInfo.icon(d) }, { k: "s", v: d.name }]));
        },
        tray: look => look === "icon" ? [{ k: "g", v: "tray" }] : [{ k: "g", v: "tray" }, { k: "t", v: String(SystemTray.items.values.length) }],
        servers: look => look === "icon" ? [{ k: "g", v: "server" }] : kept([{ k: "g", v: "server" }, { k: "t", v: String(Servers.count) }, look === "blocks" ? { k: "b", v: Servers.count === 0 ? 0 : Servers.starting ? 0.5 : 1, n: 7, tint: Servers.starting && !Servers.alarm ? Theme.acid : undefined } : null])
    })
    // The colour of a widget that is switched off in some way.
    function off(name) { return name === "volume" ? Audio.muted || !Audio.ready : name === "network" ? !Network.online : Registry.kind(name) === "own" ? Own.failed(name) : name === "servers" ? Servers.count === 0 : name === "music" ? !Media.present : false; }
}
