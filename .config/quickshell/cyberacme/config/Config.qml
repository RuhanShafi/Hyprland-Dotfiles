pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Every setting and its default. Your changes are saved in settings.json, which holds only what
// differs from these. Read with Config.bar.top, change with Config.set("bar.top", [...]).
Singleton {
    id: root

    readonly property int version: 1
    readonly property var defaults: ({
        bar: {
            top: ["music", "wallpaper", "cpu", "memory", "temperature", "network", "weather", "clock"],
            rail: ["menu", "workspaces", "wallpaper", "status", "tray", "bluetooth", "volume", "battery", "notifications"],
            spectrum: true,
            topSize: 30,
            railSize: 48
        },
        fonts: {
            // The first one installed is used.
            display: ["KH Interference", "KH Interference TRIAL", "Adwaita Sans"],
            mono: ["PP Fraktion Mono", "Space Mono", "monospace"],
            text: ["PP Fraktion Sans", "Adwaita Sans", "sans-serif"]
        },
        colours: { followWallpaper: true },
        // windows: blocks when a window opens or closes.
        motion: { enabled: true, windows: true },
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
        launcher: { pictures: 48, maxMb: 20 },
        // effects: the falling desktop and moving pictures. slideshow: a new picture every so many minutes.
        lock: { effects: true, slideshow: true, minutes: 1, pictures: "~/Pictures/Wallpapers", maxMb: 20 },
        volume: { step: 5 },
        brightness: { step: 5, min: 1 },
        night: { temperature: 5000 },
        battery: { warn: 30, critical: 15 },
        temperature: { critical: 80 },
        weather: { city: "Canberra", minutes: 60 }
    })

    property var overrides: ({})
    // Why the settings file could not be used, or "" when all is well.
    property string problem: ""

    readonly property var bar: section("bar")
    readonly property var fonts: section("fonts")
    readonly property var colours: section("colours")
    readonly property var motion: calm ? Object.assign(section("motion"), { enabled: false }) : section("motion")
    // The lock screen has its own switch for effects, and sets this when it is off.
    property bool calm: false
    readonly property var osd: section("osd")
    readonly property var media: section("media")
    readonly property var nowPlaying: section("nowPlaying")
    readonly property var notifications: section("notifications")
    readonly property var session: section("session")
    readonly property var clipboard: section("clipboard")
    readonly property var launcher: section("launcher")
    readonly property var lock: section("lock")
    readonly property var volume: section("volume")
    readonly property var brightness: section("brightness")
    readonly property var night: section("night")
    readonly property var battery: section("battery")
    readonly property var temperature: section("temperature")
    readonly property var weather: section("weather")

    function sameKind(a, b) {
        return Array.isArray(a) === Array.isArray(b) && typeof a === typeof b;
    }

    // Defaults with your changes on top. A value of the wrong kind is ignored.
    function section(name) {
        const mine = overrides[name] ?? {}, out = Object.assign({}, defaults[name]);
        for (const key in out)
            if (key in mine && sameKind(mine[key], out[key])) out[key] = mine[key];
        return out;
    }

    // Returns false, and saves nothing, if the setting does not exist or the file needs fixing.
    function set(path, value) {
        const [name, key] = path.split(".");
        if (problem !== "" || !(name in defaults) || !(key in defaults[name]) || !sameKind(value, defaults[name][key]))
            return false;
        const next = JSON.parse(JSON.stringify(overrides));
        next[name] = next[name] ?? {};
        if (JSON.stringify(value) === JSON.stringify(defaults[name][key])) delete next[name][key];
        else next[name][key] = value;
        if (Object.keys(next[name]).length === 0) delete next[name];
        overrides = next;
        file.setText(JSON.stringify(Object.assign({ version: version }, next), null, 2) + "\n");
        return true;
    }

    function read(text) {
        try {
            const data = text.trim() === "" ? {} : JSON.parse(text);
            if (typeof data !== "object" || data === null || Array.isArray(data)) throw new Error("expected { }");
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
