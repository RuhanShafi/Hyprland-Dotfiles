pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Every setting and its default. Your changes are saved in settings.json, which holds only what
// differs from these. Read with Config.bar.top, change with Config.set("bar.top", [...]).
Singleton {
    id: root

    readonly property int version: 2     // 2: the "tray" of before is the "drawer", with the system tray in it
    readonly property var defaults: ({
        bar: {
            top: ["music", "wallpaper", "cpu", "memory", "temperature", "network", "weather", "clock"],
            rail: ["menu", "workspaces", "wallpaper", "status", "drawer", "servers", "bluetooth", "volume", "battery", "notifications"],
            // What you chose for each gap, divider and group, by name, and what is in the drawer: { drawer: { items: ["tray"] } }. services/Bars.qml has more.
            extras: {},
            spectrum: true,
            // Screens with bars of their own: { "DP-1": { top: [...], rail: [...], topSize: 36, looks: { clock: "time" } } }.
            screens: {},
            // Bars that are off on every screen, as in a preset without the vertical one.
            off: [],
            // hide: "full" for only under full-screen apps, or "point" to hide until you point at the edge. twice: the same widget on two
            // screens, or only where you are. full: when there is no room, "shrink" all of it, or "short" for shorter looks.
            hide: "full", twice: true, full: "shrink",
            // Which edge, for each screen: on its own, and what differs while another one is connected.
            places: {},
            docked: {},
            topSize: 30,
            railSize: 48
        },
        // Whole bars to switch between. use: the one in use, whose own entry is only brought up to date when you leave it.
        // back: the one to return to after it switched by itself. services/Presets.qml has more.
        presets: { saved: { use: "everyday", back: "", list: {
            everyday: { name: "Everyday", key: 1, when: "never", bar: {}, widgets: {} },
            work: { name: "Work", key: 2, when: "never", bar: { top: ["workspaces", "gap:1", "clock", "gap:2", "cpu", "network"], rail: ["menu", "notifications", "wallpaper", "servers", "volume", "battery"] }, widgets: { workspaces: { look: "numbers" }, clock: { look: "next" }, network: { look: "name" } } },
            gaming: { name: "Gaming", key: 3, when: "never", bar: { top: ["menu", "workspaces", "cpu", "temperature", "wallpaper", "volume", "battery", "clock"], rail: [], off: ["rail"], spectrum: false }, widgets: { workspaces: { look: "dots" }, temperature: { look: "blocks" }, clock: { look: "time" } } },
            saver: { name: "Saver", key: 0, when: "never", bar: { top: ["menu", "workspaces", "gap:1", "battery", "clock"], rail: [], off: ["rail"], spectrum: false }, widgets: { workspaces: { look: "dots" }, battery: { look: "time" }, clock: { look: "time" } } }
        } } },
        // Widgets you made: { "own:1": { name: "Updates", command: "checkupdates | wc -l", every: 3600 } }. services/Own.qml runs them.
        own: { widgets: {} },
        fonts: {
            // The first one installed is used: Nerd Fonts that terminals often come with, then whatever there is.
            display: ["JetBrainsMono Nerd Font", "CaskaydiaCove Nerd Font", "FiraCode Nerd Font", "Hack Nerd Font", "MesloLGS Nerd Font", "monospace"],
            mono: ["JetBrainsMono Nerd Font", "CaskaydiaCove Nerd Font", "FiraCode Nerd Font", "Hack Nerd Font", "MesloLGS Nerd Font", "monospace"],
            text: ["JetBrainsMono Nerd Font", "CaskaydiaCove Nerd Font", "FiraCode Nerd Font", "Hack Nerd Font", "MesloLGS Nerd Font", "sans-serif"]
        },
        // from: "wallpaper" or "colour" (both through matugen), or "scheme" for a ready-made one. style: matugen's, or "skwd" for
        // the ones skwd makes. source: which colour in the wallpaper, most common first. tone: matugen's contrast, in percent.
        // colour: the one to start from. scheme: from theme/Schemes.qml, and mine: what you changed, { scheme: { role: colour } }.
        // apps: GTK and Qt apps get the colours too, and with appsFont the font of `fonts.text`.
        // panels: how much of the wallpaper dark areas take, in percent. contrast: the least a colour has on ink.
        colours: { from: "wallpaper", style: "skwd", source: 0, tone: 0, colour: "#7FC4B8", scheme: "default", mine: {}, terminal: true, apps: true, appsFont: true, panels: 55, contrast: 6 },
        // windows, workspaces: blocks when a window opens or closes, or the workspace changes.
        // speed: how long things take, 1 is normal. cell: the size of a block. pictures: never quite settle,
        // restless: by how much, in percent. saver: pictures stand still on battery. drift: how fast the settings pages pass by,
        // in percent, and driftSaver: not on battery.
        motion: { enabled: true, windows: true, workspaces: true, speed: 1, cell: 6, pictures: true, restless: 100, saver: false, drift: 100, driftSaver: false },
        // Given to Hyprland while the shell runs. Its own appearance.lua has the same values.
        windows: { edge: 8, between: 6, border: 2, corner: 14, corners: "cut", active: 90, others: 80, blur: 5, shadow: true, tint: true },
        // fold: windows from a monitor you unplug move to the same workspace on the other screen. split_workspaces.lua reads this.
        workspaces: { fold: true },
        // view: "stack" for the list beside a stack of workspaces, or Flip 3D with "workspaces" or "windows". empty: show those without windows.
        overview: { view: "stack", empty: true, effects: true, release: false },
        osd: { levelMs: 1500, eventMs: 3000 },
        // coverEffect: album covers as moving data, like every other picture.
        media: { coverEffect: true },
        nowPlaying: { show: false, ms: 5000 },
        // silence: 0 off, -1 always, or the time it ends. rules: { app: "list" or "off" }.
        notifications: { ms: 10000, lowMs: 5000, popups: 3, keep: 100, silence: 0, morning: "7:30", rules: {} },
        // The power screen takes its pictures from this folder.
        session: { pictures: "~/Pictures/Wallpapers" },
        // How many copied things to keep, besides what is pinned.
        clipboard: { keep: 100 },
        // How many wallpapers the launcher picks each time, one for each option, and the biggest file it takes.
        // start: the category it opens on, or "Last". often: most used first. web: offer a search.
        launcher: { pictures: 48, maxMb: 20, start: "Apps", often: true, web: true },
        // effects: all of these at once. fall, rise: the desktop comes apart, and back together. pace: how long both take, 1 is normal.
        // cell: the size of a block. heap: what is left along the bottom, jumps: how far it jumps as you type, restless: how much of
        // the picture is loose, dim: how much darker it is, all in percent. shake: a wrong password tears the picture. slideshow: a new picture every so many minutes.
        // music, notices: show what is playing, and how many notifications wait. events: today's and the next one, as "off", "time" or "title".
        lock: { effects: true, fall: true, rise: true, pace: 1, cell: 6, heap: 100, jumps: 100, shake: true, restless: 100, dim: 20, slideshow: true, minutes: 1, music: true, notices: true, events: "title", pictures: "~/Pictures/Wallpapers", maxMb: 20, layout: {} },
        // Standby: the lock screen's look without locking. screen: "laptop", "here" for the one you are on, or "all".
        // popups: notifications still pop up elsewhere meanwhile. moving: its picture keeps shifting.
        // layout, for both: where the pieces are, see services/Pieces.qml. sync: Standby has the lock screen's.
        standby: { screen: "laptop", popups: true, moving: true, sync: true, layout: {} },
        // The focus timer, in minutes: how long, and the break after it.
        focus: { minutes: 25, rest: 5 },
        // sound: a tick when it changes, while nothing else plays.
        volume: { step: 5, sound: true },
        // battery: how full each connected device is, on the bar.
        bluetooth: { battery: true },
        // local, docker, services: what the Servers menu lists. units: which services, ignore: ports it leaves out, both with
        // spaces between. alert: a notification when a container crashes. hide: not on the bar while nothing runs.
        // count: services that are on count as running too.
        servers: { local: true, docker: true, services: true, units: "tailscaled vsftpd sshd", ignore: "", alert: true, hide: true, count: false },
        brightness: { step: 5, min: 1 },
        // soon: minutes before an event that the clock counts down, or 0. add: the calendar new events go to, by its id.
        // stay: reminders wait until you close them.
        calendar: { soon: 60, add: "", stay: true },
        // Minutes without touching anything. Same as hypridle.conf; scripts/timers.py passes on changes.
        idle: { dim: 2.5, lock: 5, off: 5.5, sleep: 30 },
        // Same as hyprsunset.conf, passed on in the same way.
        night: { temperature: 5000, from: "18:00", to: "7:30" },
        battery: { warn: 30, critical: 15 },
        temperature: { critical: 80 },
        weather: { city: "Canberra", minutes: 60 },
        // How you arranged each submenu. services/Menus.qml has its sections.
        menus: { system: {}, network: {}, weather: {}, calendar: {}, music: {}, volume: {}, servers: {}, battery: {}, bluetooth: {}, notifications: {} },
        // What differs about each widget on the bars, by its name in Registry.qml: { look: "time", right: "timer" }. services/Widgets.qml has the list.
        widgets: { menu: {}, workspaces: {}, wallpaper: {}, status: {}, drawer: {}, tray: {}, servers: {}, bluetooth: {}, volume: {}, battery: {}, notifications: {}, music: {}, cpu: {}, memory: {}, temperature: {}, network: {}, weather: {}, clock: {} }
    })

    property var overrides: ({})
    // Why the settings file could not be used, or "" when all is well.
    property string problem: ""

    // Each goes through text, so that a change in one section does not disturb what reads another.
    readonly property string barText: JSON.stringify(section("bar"))
    readonly property var bar: JSON.parse(barText)
    readonly property string presetsText: JSON.stringify(section("presets"))
    readonly property var presets: JSON.parse(presetsText)
    readonly property string ownText: JSON.stringify(section("own"))
    readonly property var own: JSON.parse(ownText)
    readonly property string fontsText: JSON.stringify(section("fonts"))
    readonly property var fonts: JSON.parse(fontsText)
    readonly property string coloursText: JSON.stringify(section("colours"))
    readonly property var colours: JSON.parse(coloursText)
    readonly property string motionText: JSON.stringify(locking ? lockMotion : section("motion"))
    readonly property var motion: JSON.parse(motionText)
    // The lock screen moves in its own way. lock.qml sets `locking`; its picture in the settings menu uses lockMotion.
    property bool locking: false
    readonly property var lockMotion: { const all = section("motion"), mine = section("lock"); return Object.assign(all, { enabled: all.enabled && mine.effects, speed: mine.pace, cell: mine.cell, pictures: mine.restless > 0, restless: mine.restless }); }
    readonly property string windowsText: JSON.stringify(section("windows"))
    readonly property var windows: JSON.parse(windowsText)
    readonly property string workspacesText: JSON.stringify(section("workspaces"))
    readonly property var workspaces: JSON.parse(workspacesText)
    readonly property string osdText: JSON.stringify(section("osd"))
    readonly property var osd: JSON.parse(osdText)
    readonly property string mediaText: JSON.stringify(section("media"))
    readonly property var media: JSON.parse(mediaText)
    readonly property string nowPlayingText: JSON.stringify(section("nowPlaying"))
    readonly property var nowPlaying: JSON.parse(nowPlayingText)
    readonly property string notificationsText: JSON.stringify(section("notifications"))
    readonly property var notifications: JSON.parse(notificationsText)
    readonly property string sessionText: JSON.stringify(section("session"))
    readonly property var session: JSON.parse(sessionText)
    readonly property string clipboardText: JSON.stringify(section("clipboard"))
    readonly property var clipboard: JSON.parse(clipboardText)
    readonly property string launcherText: JSON.stringify(section("launcher"))
    readonly property var launcher: JSON.parse(launcherText)
    readonly property string lockText: JSON.stringify(section("lock"))
    readonly property var lock: JSON.parse(lockText)
    readonly property string standbyText: JSON.stringify(section("standby"))
    readonly property var standby: JSON.parse(standbyText)
    readonly property string focusText: JSON.stringify(section("focus"))
    readonly property var focus: JSON.parse(focusText)
    readonly property string bluetoothText: JSON.stringify(section("bluetooth"))
    readonly property var bluetooth: JSON.parse(bluetoothText)
    readonly property string serversText: JSON.stringify(section("servers"))
    readonly property var servers: JSON.parse(serversText)
    readonly property string volumeText: JSON.stringify(section("volume"))
    readonly property var volume: JSON.parse(volumeText)
    readonly property string brightnessText: JSON.stringify(section("brightness"))
    readonly property var brightness: JSON.parse(brightnessText)
    readonly property string calendarText: JSON.stringify(section("calendar"))
    readonly property var calendar: JSON.parse(calendarText)
    readonly property string idleText: JSON.stringify(section("idle"))
    readonly property var idle: JSON.parse(idleText)
    readonly property string overviewText: JSON.stringify(section("overview"))
    readonly property var overview: JSON.parse(overviewText)
    readonly property string nightText: JSON.stringify(section("night"))
    readonly property var night: JSON.parse(nightText)
    readonly property string batteryText: JSON.stringify(section("battery"))
    readonly property var battery: JSON.parse(batteryText)
    readonly property string temperatureText: JSON.stringify(section("temperature"))
    readonly property var temperature: JSON.parse(temperatureText)
    readonly property string weatherText: JSON.stringify(section("weather"))
    readonly property var weather: JSON.parse(weatherText)
    readonly property string widgetsText: JSON.stringify(section("widgets"))
    readonly property var widgets: JSON.parse(widgetsText)
    readonly property string menusText: JSON.stringify(section("menus"))
    readonly property var menus: JSON.parse(menusText)

    function sameKind(a, b) {
        if (typeof a === "number" && !isFinite(a)) return false;
        return Array.isArray(a) === Array.isArray(b) && typeof a === typeof b;
    }

    // Defaults with your changes on top. A value of the wrong kind is ignored.
    function section(name) {
        const mine = overrides[name] ?? {}, out = Object.assign({}, defaults[name]);
        for (const key in out)
            if (key in mine && sameKind(mine[key], out[key])) out[key] = mine[key];
        return out;
    }

    function known(path) { const [name, key] = path.split("."); return name in defaults && key in defaults[name]; }
    function initial(path) { const [name, key] = path.split("."); return defaults[name][key]; }
    function value(path) { const [name, key] = path.split("."); return root[name][key]; }
    function same(a, b) { return JSON.stringify(a) === JSON.stringify(b); }

    // Returns false, and saves nothing, if the setting does not exist or the file needs fixing.
    function set(path, value, what) { return setAll([[path, value]], what); }
    // Several at once, undone together. what: the part of it that changes, or "" if this is always a step of its own.
    function setAll(pairs, what) {
        if (problem !== "" || !pairs.every(p => known(p[0]) && sameKind(p[1], initial(p[0])))) return false;
        const before = pairs.map(p => [p[0], section(p[0].split(".")[0])[p[0].split(".")[1]]]);
        if (pairs.every((p, i) => same(p[1], before[i][1]))) return true;
        put(pairs);
        const last = past[past.length - 1], now = Date.now();
        // One pull on a slider is one change.
        if (last && now - last.time < 1500 && pairs.length === 1 && last.list.length === 1 && last.list[0][0] === pairs[0][0] && last.what === what && what !== "") { last.time = now; pastChanged(); }
        else past = [...past, { time: now, list: before, what: what }].slice(-50);
        changed(pairs.map(p => p[0]));
        return true;
    }
    property var past: []              // what Undo goes back to: { time, list: [[path, value]] }
    signal changed(var paths)
    function undo() {
        const last = past[past.length - 1];
        if (!last || problem !== "") return;
        past = past.slice(0, -1); put(last.list); changed(last.list.map(p => p[0]));
    }
    function put(pairs) {
        const next = JSON.parse(JSON.stringify(overrides));
        for (const [path, value] of pairs) {
            const [name, key] = path.split(".");
            next[name] = next[name] ?? {};
            if (same(value, defaults[name][key])) delete next[name][key];
            else next[name][key] = value;
            if (Object.keys(next[name]).length === 0) delete next[name];
        }
        overrides = next; save.restart();
    }
    // Everything that differs from the defaults, as paths.
    readonly property var differing: [].concat(...Object.keys(overrides).filter(n => n in defaults).map(n => Object.keys(overrides[n]).filter(k => k in defaults[n] && sameKind(overrides[n][k], defaults[n][k])).map(k => n + "." + k)))
    // Waits for a slider to rest. Until then the file is older than what is here.
    Timer { id: save; interval: 150; onTriggered: file.setText(JSON.stringify(Object.assign({ version: root.version }, root.overrides), null, 2) + "\n") }

    // From before there was a drawer: bars, groups and what clicks do, in the settings or one preset.
    function moved(from) {
        const again = o => { for (const k of ["top", "rail", "items"]) if (Array.isArray(o?.[k])) o[k] = o[k].map(n => n === "tray" ? "drawer" : n); };
        again(from?.bar);
        for (const o of Object.values(from?.bar?.screens ?? {}).concat(Object.values(from?.bar?.extras ?? {}))) again(o);
        if (from?.widgets?.tray) { from.widgets.drawer = from.widgets.tray; delete from.widgets.tray; }
    }

    function read(text) {
        if (save.running) return;
        try {
            const data = text.trim() === "" ? {} : JSON.parse(text);
            if (typeof data !== "object" || data === null || Array.isArray(data)) throw new Error("expected { }");
            if (!(data.version >= 2)) { moved(data); Object.values(data.presets?.saved?.list ?? {}).forEach(moved); }
            delete data.version;
            problem = "";
            if (JSON.stringify(data) !== JSON.stringify(overrides)) overrides = data;
        } catch (error) {
            problem = "settings.json could not be read, so defaults are in use: " + error.message;
            overrides = {};
            console.warn(problem);
        }
    }

    readonly property string folder: Quickshell.env("CYBERACME_STATE") || Quickshell.env("HOME") + "/.local/state/cyberacme"
    Process { running: true; command: ["mkdir", "-p", root.folder]; onExited: file.path = root.folder + "/settings.json" }
    FileView {
        id: file
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.read(text())
        onLoadFailed: root.read("")
    }
}
