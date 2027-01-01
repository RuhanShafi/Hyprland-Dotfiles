pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// The only place colours, sizes, fonts and timings are set.
// skwd writes colors.json for every wallpaper. This only reads it.
Singleton {
    id: root

    // Where they come from: "wallpaper" or "colour", both through matugen, or "scheme" for a ready-made one.
    readonly property string from: ["wallpaper", "colour"].includes(Config.colours.from) ? Config.colours.from : "scheme"
    // Skwd makes some for every wallpaper too, in a way of its own.
    readonly property bool skwd: from === "wallpaper" && Config.colours.style === "skwd"
    readonly property var scheme: Schemes.find(Config.colours.scheme)
    readonly property var mine: changes(scheme.id)
    // What you changed in a scheme.
    function changes(id) { const all = Config.colours.mine[id] ?? {}, out = {}; for (const r of Schemes.roles) if (Schemes.valid(all[r])) out[r] = all[r]; return out; }
    readonly property var fixed: from === "scheme" ? Object.assign({}, scheme.colours, mine) : Schemes.list[0].colours
    readonly property var made: { if (from === "scheme") return null; const own = skwd ? null : matugen.data?.styles?.[style]; return own ?? (palette.loaded ? palette : null); }
    readonly property string style: Config.colours.style === "skwd" ? "tonal-spot" : Config.colours.style
    readonly property alias matugen: matugen
    readonly property var skwdColours: palette.loaded ? palette : null
    readonly property bool live: made !== null

    // The same with every wallpaper
    property color ink: fixed.ink
    property color bone: fixed.bone
    property color steel: fixed.steel
    property color dim: fixed.dim
    property color acid: fixed.acid        // focus, selected, on
    property color signal: fixed.signal    // critical only
    Behavior on ink { ColorAnimation { duration: root.slow } }
    Behavior on bone { ColorAnimation { duration: root.slow } }
    Behavior on steel { ColorAnimation { duration: root.slow } }
    Behavior on dim { ColorAnimation { duration: root.slow } }
    Behavior on acid { ColorAnimation { duration: root.slow } }
    Behavior on signal { ColorAnimation { duration: root.slow } }

    // From the wallpaper, or the colour you chose
    property color accent: live ? readable(made.primary) : fixed.accent
    property color music: live ? readable(made.tertiary) : fixed.music
    property color panel: live ? mix(made.surface, fixed.ink, 1 - Config.colours.panels / 100) : fixed.panel
    property color tile: live ? mix(made.surfaceContainer, fixed.ink, Math.min(1, 1.1 - Config.colours.panels / 100)) : fixed.tile
    property color line: live ? mix(made.outline, fixed.ink, 0.78) : fixed.line
    property color quiet: live ? mix(made.outline, fixed.steel, 0.7) : fixed.quiet
    Behavior on accent { ColorAnimation { duration: root.slow } }
    Behavior on music { ColorAnimation { duration: root.slow } }
    Behavior on panel { ColorAnimation { duration: root.slow } }
    Behavior on tile { ColorAnimation { duration: root.slow } }
    Behavior on line { ColorAnimation { duration: root.slow } }
    Behavior on quiet { ColorAnimation { duration: root.slow } }

    // Fonts
    readonly property string display: installed(Config.fonts.display)
    readonly property string mono: installed(Config.fonts.mono)
    readonly property string text: installed(Config.fonts.text)

    // Sizes
    readonly property int small: 13
    readonly property int normal: 15
    readonly property int large: 19
    readonly property int stroke: 3
    readonly property int cut: 26
    readonly property int gap: 8
    readonly property int pad: 24

    // Timings, in ms. All are 0 when motion is off.
    readonly property int quick: Config.motion.enabled ? 100 * Config.motion.speed : 0
    readonly property int enter: Config.motion.enabled ? 140 * Config.motion.speed : 0
    readonly property int slow: Config.motion.enabled ? 400 * Config.motion.speed : 0

    function mix(a, b, amount) {
        a = Qt.color(a); b = Qt.color(b);
        return Qt.rgba(a.r + (b.r - a.r) * amount, a.g + (b.g - a.g) * amount, a.b + (b.b - a.b) * amount, 1);
    }
    function luminance(c) {
        c = Qt.color(c);
        const part = v => v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4);
        return 0.2126 * part(c.r) + 0.7152 * part(c.g) + 0.0722 * part(c.b);
    }
    function contrast(a, b) {
        const x = luminance(a), y = luminance(b);
        return (Math.max(x, y) + 0.05) / (Math.min(x, y) + 0.05);
    }
    // Lightens a colour until it stands out on ink.
    function readable(c) {
        for (let i = 0; i < 30 && contrast(c, fixed.ink) < Config.colours.contrast; i++) c = mix(c, "#FFFFFF", 0.12);
        return Qt.color(c);
    }
    // Ink or bone, whichever is easier to read on `c`.
    function on(c) { return contrast(c, ink) >= contrast(c, bone) ? ink : bone; }

    function installed(names) {
        const have = Qt.fontFamilies();
        return names.find(name => have.includes(name)) ?? names[names.length - 1];
    }

    readonly property string cache: Quickshell.env("CYBERACME_SKWD") || Quickshell.env("HOME") + "/.cache/skwd-wall-v2"

    // The wallpaper as a still picture. Videos give their thumbnail.
    property url wallpaper: ""
    property bool wallpaperMoves: false   // a video or scene, so the still only roughly matches

    QtObject {
        id: palette
        property bool loaded: false
        property string primary
        property string tertiary
        property string surface
        property string surfaceContainer
        property string outline
        readonly property var keys: ["primary", "tertiary", "surface", "surfaceContainer", "outline"]
        // Half-written or incomplete files are ignored, so the last good colours stay.
        function read(text) {
            try {
                const data = JSON.parse(text);
                if (!keys.every(key => /^#[0-9a-f]{6}$/i.test(data[key]))) return;
                keys.forEach(key => palette[key] = data[key]);
                loaded = true;
            } catch (error) {}
        }
    }
    // What matugen made, written by services/Palette.qml.
    FileView {
        id: matugen
        property var data: null
        path: root.from !== "scheme" && !root.skwd ? Config.folder + "/palette.json" : ""
        watchChanges: true; blockLoading: true; printErrors: false
        onFileChanged: reload()
        onLoaded: { try { const d = JSON.parse(text()); if (Schemes.valid(d.styles["tonal-spot"].primary)) data = d; } catch (error) {} }
    }
    FileView {
        path: root.cache + "/colors.json"
        watchChanges: true; blockLoading: true; printErrors: false
        onFileChanged: reload()
        onLoaded: palette.read(text())
    }
    FileView {
        path: root.cache + "/last-wallpaper.json"
        watchChanges: true; blockLoading: true; printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                const data = JSON.parse(text());
                const still = data.thumb || (data.type === "static" ? data.path : "");
                root.wallpaperMoves = data.type !== "static";
                if (still) root.wallpaper = "file://" + still.split("/").map(encodeURIComponent).join("/");
            } catch (error) {}
        }
    }
}
