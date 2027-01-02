pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.config
import qs.theme

// The settings menu: whether it is open, its pages, and what every setting is called and can be.
// The values themselves are in Config. The pages draw what is listed here, and so does the search.
Singleton {
    id: root
    property bool open: false
    property bool present: false       // stays true while it breaks up
    property string screen: ""
    property int page: -1              // -1 is the front
    property int tile: 0               // chosen on the front, or the last one open
    property real belt: 0              // how far the front has turned
    property string find: ""
    property string aim: ""            // the setting a page was opened for
    property bool scrolls: false       // the open page is longer than the screen
    property int hit: 0                // chosen while searching
    property int act: 0
    property string problem: ""
    readonly property string trouble: Config.problem || problem || Timers.problem

    readonly property var pages: [
        { name: "Colours", file: "Colours", about: "From your wallpaper, from one colour, or a ready-made scheme." },
        { name: "Bars", file: "Bars", about: "Click a widget to change it. Drag it along its bar, or off it to put it away. The real bars follow." },
        { name: "Windows", file: "Windows", about: "The corner of two windows, ten times life size. Your real windows follow." },
        { name: "Overview", file: "Overview", about: "Super + Tab. Three ways to see everything that is open." },
        { name: "Motion", file: "Motion", about: "Everything breaks apart and rebuilds in blocks. Move along the strip to see any moment." },
        { name: "Typeface", file: "Typeface", about: "Any font you have, for each of three jobs. Point at one to try it, click to keep it." },
        { name: "Shortcuts", file: "Shortcuts", about: "Every shortcut you have, on a keyboard. Enter opens it.", go: () => Shortcuts.show() },
        { name: "Notifications", file: "Notifications", about: "What pops up, for how long, and who may do it." },
        { name: "Launcher", file: "Launcher", about: "Also the clipboard, the calendar, and the folder every picture in the shell comes from." },
        { name: "Lock", file: "Lock", about: "What happens when you walk away." },
        { name: "Levels", file: "Levels", about: "When the shell steps in, and how far each key press goes." },
        { name: "Changes", file: "Changes", about: "Everything you have changed, and what it was." }
    ]

    // ---- Every setting. `kind` is flip, slide or pick; "own" ones are drawn by their page.
    // `also` lists settings that always follow this one, `needs` what has to be set for it to do anything.
    function percent(v) { return Math.round(v) + "%"; }
    function pieces(v) { const n = Object.keys(v).length; return n === 0 ? "As it was" : n + (n === 1 ? " piece" : " pieces"); }
    function pixels(v) { return v + " px"; }
    function seconds(v) { return v / 1000 + " s"; }
    function minutes(v) { return v % 1 ? Math.floor(v) + ":" + String(Math.round(v % 1 * 60)).padStart(2, "0") : v + " min"; }
    readonly property var all: [
        { page: 0, path: "colours.from", name: "Colours from", note: "The wallpaper, one you pick, or ready-made", kind: "pick", options: [["Wallpaper", "wallpaper"], ["One colour", "colour"], ["Scheme", "scheme"]] },
        { page: 0, path: "colours.style", name: "Matugen style", note: "How the rest is made from the wallpaper or your colour", kind: "own", show: v => styles.find(s => s[0] === v)?.[1] ?? "Skwd's own" },
        { page: 0, path: "colours.source", name: "Colour in the wallpaper", note: "Which one matugen starts from, most common first", kind: "own", show: v => "Number " + (v + 1) },
        { page: 0, path: "colours.tone", name: "Matugen contrast", note: "0 is as designed", kind: "slide", from: -100, to: 100, step: 10, show: v => (v > 0 ? "+" : "") + v },
        { page: 0, path: "colours.colour", name: "Colour to start from", note: "When colours come from one colour", kind: "own", show: v => v },
        { page: 0, path: "colours.scheme", name: "Colour scheme", note: "Default, or Catppuccin", kind: "pick", options: Schemes.list.map(s => [s.name, s.id]), needs: [["colours.from", "scheme"]] },
        { page: 0, path: "colours.mine", name: "Colours you changed", note: "In the schemes", kind: "own", show: v => { const n = Schemes.list.reduce((sum, s) => sum + Object.keys(Theme.changes(s.id)).length, 0); return n === 0 ? "None" : n + (n === 1 ? " colour" : " colours"); } },
        { page: 0, path: "colours.terminal", name: "Colour the terminal too", note: "Off leaves it to kitty.conf", kind: "flip" },
        { page: 0, path: "colours.apps", name: "Colour GTK and Qt apps too", note: "Off puts back what they had before", kind: "flip" },
        { page: 0, path: "colours.appsFont", name: "The shell's font in apps", note: "The one for sentences, in menus and buttons", kind: "flip", needs: [["colours.apps", true]] },
        { page: 0, path: "colours.panels", name: "Colour in panels", note: "How far dark areas take it", kind: "slide", from: 0, to: 100, step: 5, show: percent },
        { page: 0, path: "colours.contrast", name: "Contrast", note: "The least on black", kind: "slide", from: 4.5, to: 10, step: 0.5, show: v => v + " to 1" },

        ...Object.keys(Widgets.all).filter(n => !Registry.items[n].made && Object.values(Widgets.defs[n]).some(d => !d.path)).map(n => ({ page: 1, path: "widgets." + n, name: Widgets.title(n) + " on the bar", note: "Its look, when it shows and what clicks do", kind: "own", show: v => { const c = Object.keys(v).length; return c === 0 ? "As it was" : c + (c === 1 ? " change" : " changes"); } })),
        ...Object.keys(Menus.all).map(n => ({ page: 1, path: "menus." + n, name: Menus.all[n].title + " submenu", note: "Its sections: where, how big, and which", kind: "own", show: v => Object.keys(v).length === 0 ? "As it was" : "Arranged" })),
        { page: 1, path: "bar.topSize", name: "Horizontal bar", note: "Height", kind: "slide", from: 26, to: 40, step: 1, show: pixels },
        { page: 1, path: "bar.railSize", name: "Vertical bar", note: "Width", kind: "slide", from: 44, to: 64, step: 2, show: pixels },
        { page: 1, path: "bar.spectrum", name: "Sound in the wallpaper strip", note: "Bars that move with the music", kind: "flip" },
        { page: 1, path: "bar.places", name: "Where the bars are", note: "Which edge, or off, for a screen on its own", kind: "own", show: v => Sides.told(v, "Top, left") },
        { page: 1, path: "bar.docked", name: "Bars with a monitor", note: "Switches by itself when you plug one in", kind: "own", show: v => Sides.told(v, "The same") },
        { page: 1, path: "bar.top", name: "On the horizontal bar", note: "Widgets, groups, gaps and dividers", kind: "own", show: v => v.length + " pieces" },
        { page: 1, path: "bar.rail", name: "On the vertical bar", note: "Widgets, groups, gaps and dividers", kind: "own", show: v => v.length + " pieces" },
        { page: 1, path: "presets.saved", name: "Presets", note: "Whole bars to switch between", kind: "own", stays: true, show: v => { const n = Object.keys(v.list ?? {}).length; return n + (n === 1 ? " preset" : " presets"); } },
        { page: 1, path: "own.widgets", name: "Widgets you made", note: "From what a command prints", kind: "own", stays: true, show: v => { const n = Object.keys(v).length; return n === 0 ? "None" : String(n); } },
        { page: 1, path: "bar.screens", name: "Screens with their own bars", note: "Other widgets, looks and sizes", kind: "own", show: v => Sides.told(v, "None") },
        { page: 1, path: "bar.off", name: "Bars that are off everywhere", note: "As in a preset with one bar", kind: "own", show: v => v.length === 0 ? "None" : v.map(b => b === "top" ? "Horizontal" : "Vertical").join(", ") },
        { page: 1, path: "bar.hide", name: "Hide the bars", note: "In full screen, or until you point at the edge", kind: "pick", options: [["In full screen", "full"], ["Until I point", "point"]] },
        { page: 1, path: "bar.twice", name: "The same widget on two screens", note: "Off shows it only where you are", kind: "flip" },
        { page: 1, path: "bar.full", name: "When a bar is full", note: "Everything shrinks, or the last ones become icons", kind: "pick", options: [["Shrink all", "shrink"], ["Shorter looks", "short"]] },
        { page: 1, path: "bar.extras", name: "Groups, drawer, gaps and dividers", note: "What is in them, and how they look", kind: "own", show: v => { const c = Object.keys(v).length; return c === 0 ? "None changed" : c + " changed"; } },

        { page: 2, path: "windows.edge", name: "Edge gap", note: "", kind: "slide", from: 0, to: 24, step: 1, show: v => v },
        { page: 2, path: "windows.between", name: "Between two", note: "", kind: "slide", from: 0, to: 24, step: 2, show: v => v },
        { page: 2, path: "windows.border", name: "Border", note: "", kind: "slide", from: 0, to: 6, step: 1, show: v => v },
        { page: 2, path: "windows.corner", name: "Corner size", note: "", kind: "slide", from: 0, to: 30, step: 2, show: v => v },
        { page: 2, path: "windows.corners", name: "Corners", note: "", kind: "pick", options: [["Cut", "cut"], ["Round", "round"], ["Square", "square"]] },
        { page: 2, path: "windows.active", name: "Window in use", note: "How solid", kind: "slide", from: 50, to: 100, step: 5, show: percent },
        { page: 2, path: "windows.others", name: "The others", note: "How solid", kind: "slide", from: 50, to: 100, step: 5, show: percent },
        { page: 2, path: "windows.blur", name: "Blur behind", note: "", kind: "slide", from: 0, to: 10, step: 1, show: v => v === 0 ? "Off" : v },
        { page: 2, path: "windows.shadow", name: "Hard shadow", note: "Floating windows only", kind: "flip" },
        { page: 2, path: "windows.tint", name: "Border takes the wallpaper", note: "A tint, on windows you are not using", kind: "flip" },
        { page: 2, path: "workspaces.fold", name: "Bring windows back", note: "From 11 to 20, when you unplug a monitor", kind: "flip" },

        { page: 3, path: "overview.view", name: "Overview", note: "What Super + Tab opens", kind: "pick", options: [["Stack", "stack"], ["Flip workspaces", "workspaces"], ["Flip windows", "windows"]] },
        { page: 3, path: "overview.empty", name: "Empty workspaces", note: "Off shows those in use, and where you are", kind: "flip" },
        { page: 3, path: "overview.effects", name: "Effects on windows", note: "Off shows windows and workspaces as they are", kind: "flip" },
        { page: 3, path: "overview.release", name: "Go when you let go", note: "Hold Super, tap Tab, let go of both. No search then", kind: "flip" },

        { page: 4, path: "motion.enabled", name: "Motion", note: "Off makes everything appear at once", kind: "flip" },
        { page: 4, path: "motion.speed", name: "Speed", note: "How panels come and go", kind: "pick", options: [["Slow", 1.5], ["Normal", 1], ["Fast", 0.6]] },
        { page: 4, path: "motion.cell", name: "Block size", note: "", kind: "slide", from: 3, to: 12, step: 1, show: pixels },
        { page: 4, path: "motion.windows", name: "Windows opening and closing", note: "", kind: "flip" },
        { page: 4, path: "motion.workspaces", name: "Workspaces changing", note: "Up and down, never under the bars", kind: "flip" },
        { page: 4, path: "motion.pictures", name: "Moving pictures", note: "Wallpapers in the shell never quite settle", kind: "flip" },
        { page: 4, path: "motion.restless", name: "How restless", note: "Share of blocks that are loose", kind: "slide", from: 20, to: 300, step: 20, show: percent },
        { page: 4, path: "motion.drift", name: "Settings pages drift", note: "How fast, while you leave it alone", kind: "slide", from: 0, to: 200, step: 25, show: v => v === 0 ? "Off" : percent(v) },
        { page: 4, path: "motion.driftSaver", name: "No drifting on battery", note: "The arrows still turn them", kind: "flip" },
        { page: 4, path: "motion.saver", name: "Still on battery", note: "Panels still move, pictures do not", kind: "flip" },
        { page: 4, path: "media.coverEffect", name: "Album covers", note: "The same effect on the music you play", kind: "flip" },
        { page: 4, path: "lock.effects", name: "Lock screen effects", note: "Each one is on the Lock page", kind: "flip" },

        { page: 5, path: "fonts.display", name: "Headings", note: "And big numbers", kind: "own", show: Theme.installed },
        { page: 5, path: "fonts.mono", name: "Readings", note: "Notes and small numbers", kind: "own", show: Theme.installed },
        { page: 5, path: "fonts.text", name: "Sentences", note: "What notifications and people say", kind: "own", show: Theme.installed },

        { page: 7, path: "notifications.ms", name: "Stay on screen", note: "", kind: "slide", from: 2000, to: 30000, step: 1000, show: seconds },
        { page: 7, path: "notifications.lowMs", name: "Less important ones", note: "", kind: "slide", from: 1000, to: 30000, step: 1000, show: seconds },
        { page: 7, path: "notifications.popups", name: "Show at once", note: "The rest wait in the list", kind: "slide", from: 1, to: 5, step: 1, show: v => v },
        { page: 7, path: "notifications.silence", name: "Silence", note: "", kind: "own", show: v => v === 0 ? "Off" : v < 0 ? "On" : "Until " + Qt.formatTime(new Date(v), "H:mm") },
        { page: 7, path: "notifications.rules", name: "Rules for each app", note: "", kind: "own", show: v => { const n = Object.keys(v).length; return n === 0 ? "None" : n + (n === 1 ? " app" : " apps"); } },
        { page: 7, path: "nowPlaying.show", name: "Announce songs", note: "A small card under the title, Spotify only", kind: "flip" },
        { page: 7, path: "nowPlaying.ms", name: "Song card stays", note: "", kind: "slide", from: 2000, to: 15000, step: 1000, show: seconds },
        { page: 7, path: "osd.levelMs", name: "Volume and brightness", note: "How long the level stays", kind: "slide", from: 500, to: 5000, step: 250, show: seconds },
        { page: 7, path: "osd.eventMs", name: "Other messages", note: "Charging, night light, caps", kind: "slide", from: 1000, to: 8000, step: 500, show: seconds },

        { page: 8, path: "session.pictures", name: "Picture folder", note: "Launcher, lock screen and power screen", kind: "own", show: v => v, also: ["lock.pictures"] },
        { page: 8, path: "launcher.pictures", name: "Wallpapers each time", note: "One for each option", kind: "slide", from: 12, to: 96, step: 12, show: v => v },
        { page: 8, path: "launcher.maxMb", name: "Skip files over", note: "Slow to load", kind: "slide", from: 5, to: 100, step: 5, show: v => v + " MB", also: ["lock.maxMb"] },
        { page: 8, path: "launcher.start", name: "Open on", note: "", kind: "pick", options: [["Apps", "Apps"], ["Windows", "Windows"], ["Files", "Files"], ["Last used", "Last"]] },
        { page: 8, path: "launcher.often", name: "Most used first", note: "Off sorts apps by name", kind: "flip" },
        { page: 8, path: "launcher.web", name: "Offer a web search", note: "At the end, when you type", kind: "flip" },
        { page: 8, path: "calendar.soon", name: "Next event on the clock", note: "How long before", kind: "slide", from: 0, to: 180, step: 15, show: v => v === 0 ? "Off" : Agenda.away(v) },
        { page: 8, path: "calendar.stay", name: "Reminders wait for you", note: "Off lets them go like other notifications", kind: "flip" },
        { page: 8, path: "calendar.add", name: "New events go to", note: "Click the calendar's name in the calendar panel", kind: "own", show: v => Agenda.place?.name ?? "Nowhere" },
        { page: 8, path: "clipboard.keep", name: "Copied things to keep", note: "Besides pinned ones", kind: "slide", from: 20, to: 200, step: 20, show: v => v },

        { page: 9, path: "lock.slideshow", name: "Slideshow on the lock screen", note: "From the folder on the Launcher page", kind: "flip" },
        { page: 9, path: "lock.minutes", name: "New picture every", note: "", kind: "slide", from: 1, to: 30, step: 1, show: minutes },
        { page: 9, path: "lock.music", name: "Show what is playing", note: "On the lock screen", kind: "flip" },
        { page: 9, path: "lock.notices", name: "Show how many notifications wait", note: "The number, never what they say", kind: "flip" },
        { page: 9, path: "lock.events", name: "Events", note: "Anyone near can read them", kind: "pick", options: [["Off", "off"], ["Times", "time"], ["Names too", "title"]] },
        { page: 9, path: "standby.screen", name: "Standby shows on", note: "Super + Shift + L. The laptop's own screen, if it is on", kind: "pick", options: [["Laptop", "laptop"], ["Where you are", "here"], ["Every screen", "all"]] },
        { page: 9, path: "standby.popups", name: "Pop-ups during Standby", note: "Off: they only go to Standby. Urgent ones still pop up", kind: "flip" },
        { page: 9, path: "standby.moving", name: "Standby picture moves", note: "Still uses less power", kind: "flip" },
        { page: 9, path: "lock.layout", name: "Arrange the lock screen", note: "Move, size and hide everything on it", kind: "own", show: v => root.pieces(v) },
        { page: 9, path: "standby.layout", name: "Arrange Standby", note: "Move, size and hide everything on it", kind: "own", show: v => root.pieces(v) },
        { page: 9, path: "standby.sync", name: "Standby looks like the lock screen", note: "Or each has its own arrangement", kind: "own", show: v => v ? "Same" : "Its own" },
        { page: 9, path: "focus.minutes", name: "Focus", note: "How long. The timer on the lock screen and Standby", kind: "slide", from: 5, to: 60, step: 5, show: minutes },
        { page: 9, path: "focus.rest", name: "Break", note: "How long, after that", kind: "slide", from: 5, to: 30, step: 5, show: minutes },
        { page: 9, path: "lock.fall", name: "Desktop falls apart", note: "When it locks", kind: "flip" },
        { page: 9, path: "lock.rise", name: "Desktop comes back together", note: "When you unlock", kind: "flip" },
        { page: 9, path: "lock.pace", name: "Lock screen speed", note: "Both of those, and its numbers", kind: "pick", options: [["Slow", 1.5], ["Normal", 1], ["Fast", 0.6]] },
        { page: 9, path: "lock.cell", name: "Lock screen blocks", note: "How big", kind: "slide", from: 3, to: 12, step: 1, show: pixels },
        { page: 9, path: "lock.shake", name: "Wrong password shakes it", note: "And tears the picture", kind: "flip" },
        { page: 9, path: "lock.heap", name: "Debris", note: "Left along the bottom", kind: "slide", from: 0, to: 200, step: 25, show: v => v === 0 ? "None" : percent(v) },
        { page: 9, path: "lock.jumps", name: "Jumps as you type", note: "How high", kind: "slide", from: 0, to: 200, step: 25, show: v => v === 0 ? "Off" : percent(v) },
        { page: 9, path: "lock.restless", name: "Loose blocks", note: "In the lock screen picture", kind: "slide", from: 0, to: 300, step: 20, show: v => v === 0 ? "Still" : percent(v) },
        { page: 9, path: "lock.dim", name: "Darken the picture", note: "So that the time stands out", kind: "slide", from: 0, to: 80, step: 5, show: v => v === 0 ? "Off" : percent(v) },
        { page: 9, path: "idle.dim", name: "Dims after", note: "", kind: "own", show: minutes },
        { page: 9, path: "idle.lock", name: "Locks after", note: "", kind: "own", show: minutes },
        { page: 9, path: "idle.off", name: "Screen off after", note: "", kind: "own", show: minutes },
        { page: 9, path: "idle.sleep", name: "Sleeps after", note: "", kind: "own", show: minutes },

        { page: 10, path: "night.from", name: "Night light starts", note: "", kind: "own", show: v => v },
        { page: 10, path: "night.to", name: "Night light ends", note: "", kind: "own", show: v => v },
        { page: 10, path: "night.temperature", name: "Warmth at night", note: "Lower is more orange", kind: "slide", from: 2500, to: 5800, step: 100, show: v => v + " K" },
        { page: 10, path: "battery.warn", name: "Low battery at", note: "", kind: "own", show: percent },
        { page: 10, path: "battery.critical", name: "Critical battery at", note: "", kind: "own", show: percent },
        { page: 10, path: "servers.local", name: "Servers on this computer", note: "In the Servers menu", kind: "flip" },
        { page: 10, path: "servers.docker", name: "Docker containers", note: "Grouped by project", kind: "flip" },
        { page: 10, path: "servers.services", name: "System services", note: "The ones you name", kind: "flip" },
        { page: 10, path: "servers.alert", name: "Say when one crashes", note: "A notification, for containers", kind: "flip", needs: [["servers.docker", true]] },
        { page: 10, path: "servers.hide", name: "Hide when nothing runs", note: "Super + R and \"servers\" still opens the menu", kind: "flip" },
        { page: 10, path: "servers.count", name: "Services count as running", note: "Off: they never keep the button on the bar", kind: "flip", needs: [["servers.services", true]] },
        { page: 10, path: "servers.units", name: "Which services", note: "With spaces between", kind: "own", show: v => v || "None", needs: [["servers.services", true]] },
        { page: 10, path: "servers.ignore", name: "Ports to leave out", note: "With spaces between", kind: "own", show: v => v || "None" },
        { page: 10, path: "bluetooth.battery", name: "Device batteries on the bar", note: "Under the Bluetooth sign, for those that say", kind: "flip" },
        { page: 10, path: "volume.step", name: "Volume keys", note: "Each press", kind: "slide", from: 1, to: 10, step: 1, show: percent },
        { page: 10, path: "volume.sound", name: "Sound when it changes", note: "A short tick, while nothing else plays", kind: "flip" },
        { page: 10, path: "brightness.step", name: "Brightness keys", note: "Each press", kind: "slide", from: 1, to: 20, step: 1, show: percent },
        { page: 10, path: "brightness.min", name: "Dimmest screen", note: "Never goes fully black", kind: "slide", from: 1, to: 20, step: 1, show: percent },
        { page: 10, path: "temperature.critical", name: "Too hot at", note: "The reading turns orange", kind: "slide", from: 60, to: 100, step: 5, show: v => v + "\u00b0" },
        { page: 10, path: "weather.city", name: "Weather for", note: "Checked every hour", kind: "own", show: v => v }
    ]
    // Matugen's ways of making colours.
    readonly property var styles: [["tonal-spot", "Tonal spot"], ["content", "Content"], ["expressive", "Expressive"], ["fidelity", "Fidelity"], ["fruit-salad", "Fruit salad"], ["monochrome", "Monochrome"], ["neutral", "Neutral"], ["rainbow", "Rainbow"], ["vibrant", "Vibrant"], ["smart", "Smart"]]
    // Changes one colour of the scheme in use. No colour puts it back, and no role puts them all back.
    function paint(role, colour) {
        const all = Object.assign({}, Config.colours.mine), id = Theme.scheme.id, next = role === "" ? {} : Object.assign({}, all[id]);
        if (role !== "") { if (colour === "" || Qt.colorEqual(colour, Theme.scheme.colours[role])) delete next[role]; else next[role] = colour.toUpperCase(); }
        if (Object.keys(next).length === 0) delete all[id]; else all[id] = next;
        set("colours.mine", all);
    }
    readonly property var byPath: { const out = {}; for (const e of all) out[e.path] = e; return out; }
    // Anything changed by hand in the file still shows up, by its own name.
    function entry(path) { return byPath[path] ?? { page: -1, path: path, name: path, note: "Set in the file", kind: "own", show: v => { const t = JSON.stringify(v); return t.length > 24 ? "Changed" : t; } }; }
    function shown(path, value) {
        const e = entry(path);
        if (e.kind === "flip") return value ? "On" : "Off";
        if (e.kind === "pick") return e.options.find(o => o[1] === value)?.[0] ?? String(value);
        return String(e.show(value));
    }
    function set(path, value) { return Config.setAll([path, ...(entry(path).also ?? [])].map(p => [p, value]).concat(entry(path).needs ?? [])); }
    function reset(path) { return Config.setAll([path, ...(entry(path).also ?? [])].map(p => [p, Config.initial(p)])); }
    function resetPage(index) {
        const paths = [].concat(...all.filter(e => e.page === index && !e.stays).map(e => [e.path, ...(e.also ?? [])]));
        Config.setAll(paths.filter(p => Config.differing.includes(p)).map(p => [p, Config.initial(p)]));
    }
    function resetAll() { Config.setAll(Config.differing.map(p => [p, Config.initial(p)])); }
    function nudge(path, by) {
        const e = entry(path), now = Config.value(path);
        if (e.kind === "flip") set(path, by > 0);
        else if (e.kind === "slide") set(path, tidy(e, now + by * e.step));
        else if (e.kind === "pick") { const at = e.options.findIndex(o => o[1] === now); set(path, e.options[Math.max(0, Math.min(e.options.length - 1, at + by))][1]); }
    }
    // Onto the nearest step. The last part removes what computers add to 4.7.
    function tidy(e, value) { return Number(Math.max(e.from, Math.min(e.to, e.from + Math.round((value - e.from) / e.step) * e.step)).toFixed(4)); }

    // Followers are left out: they always say the same as the one they follow.
    readonly property var followers: [].concat(...all.map(e => e.also ?? []))
    readonly property var differing: Config.differing.filter(p => !followers.includes(p)).sort((a, b) => (when[b] ?? 0) - (when[a] ?? 0))

    // When each was changed, for the Changes page.
    property var when: ({})
    Connections {
        target: Config
        function onChanged(paths) { const next = Object.assign({}, root.when); for (const p of paths) if (Config.differing.includes(p)) next[p] = Date.now(); else delete next[p]; root.when = next; note.restart(); }
    }
    Timer { id: note; interval: 400; onTriggered: times.setText(JSON.stringify(root.when) + "\n") }
    FileView { id: times; path: Config.folder + "/settings-times.json"; printErrors: false; onLoaded: { try { root.when = JSON.parse(text()); } catch (error) {} } }
    property double now: Date.now()
    Timer { interval: 20000; repeat: true; running: root.open; triggeredOnStart: true; onTriggered: root.now = Date.now() }
    function ago(path) {
        const at = when[path] ?? 0, m = Math.floor((Math.max(now, at) - at) / 60000);
        if (at === 0) return "";
        if (m < 1) return "Just now";
        if (m < 60) return m + (m === 1 ? " minute ago" : " minutes ago");
        return m < 1440 ? Math.floor(m / 60) + (m < 120 ? " hour ago" : " hours ago") : Qt.formatDate(new Date(at), "d MMMM");
    }

    // ---- Coming and going
    function show(index) {
        const here = Popouts.focused();
        if (Session.open || (here === "" && !open)) return;
        page = Math.max(-1, Math.min(pages.length - 1, index)); find = ""; problem = "";
        if (page >= 0) tile = page;
        if (open) return;
        // Always from the same place, with Shortcuts in view.
        belt = 0; if (page < 0) tile = 0;
        Popouts.close(); Overview.leave(); Shortcuts.close(); Clipboard.close(); Launcher.close(); gone.stop();
        screen = here; open = present = true;
        looking.running = facts.running = true; BatteryDetails.read(); Agenda.check();
    }
    function close() { if (!open) return; open = false; Popouts.keys = false; gone.restart(); }
    function toggle() { if (open) close(); else show(-1); }
    // To the next page, or the one before. They go round.
    function turn(by) { show(((page >= 0 ? page : tile) + by + pages.length) % pages.length); }
    Timer { id: gone; interval: 420 * Math.max(1, Config.motion.speed); onTriggered: root.present = false }
    // The bars still work while it is up, and what they open belongs on top.
    Connections { target: Popouts; enabled: root.open; function onCurrentChanged() { if (Popouts.current !== "") root.close(); } }
    Connections { target: Hyprland; enabled: root.open; function onRawEvent(event) { if (["workspacev2", "activespecial"].includes(event.name)) root.close(); } }

    // ---- Search
    function search(text) { find = text.replace(/^\s+/, ""); hit = 0; act = 0; }
    // A page without settings is found by its name.
    readonly property var plain: pages.map((p, i) => ({ page: i, path: "", name: p.name, note: p.about, kind: "page", go: p.go })).filter(e => e.go)
    readonly property var hits: {
        const words = find.toLowerCase().split(/\s+/).filter(w => w);
        if (words.length === 0) return [];
        const fits = e => { const text = [e.name, e.note, pages[e.page].name].join(" ").toLowerCase(); return words.every(w => text.includes(w)); };
        const rank = e => e.name.toLowerCase().startsWith(words[0]) ? 0 : words.every(w => e.name.toLowerCase().includes(w)) ? 1 : 2;
        return all.concat(plain).filter(fits).sort((a, b) => rank(a) - rank(b));
    }
    readonly property var item: hits[Math.min(hit, hits.length - 1)] ?? null
    readonly property var acts: {
        if (!item) return [];
        const e = item, open = [{ text: "Open page", run: () => { aim = e.path; show(e.page); } }];
        if (e.kind === "flip") return [{ text: Config.value(e.path) ? "Turn off" : "Turn on", run: () => set(e.path, !Config.value(e.path)) }].concat(open);
        if (e.kind === "pick") return e.options.map(o => ({ text: o[0], run: () => set(e.path, o[1]) })).concat(open);
        if (e.kind === "page") return [{ text: "Open " + e.name.toLowerCase(), run: e.go }].concat(open);
        return open;
    }

    // ---- Pictures: every one in your folder, with its size, and skwd's small copies of them. Read when this opens.
    property var files: []             // { path, bytes, small, big }
    property var shots: []             // this time's, for the pages
    readonly property int skipped: files.filter(f => f.bytes > Config.launcher.maxMb * 1e6).length
    function shot(i, big) { const f = shots.length > 0 ? shots[i % shots.length] : null; return f ? Clipboard.address(big ? f.big : f.small) : ""; }
    // The picture itself, for where the smaller copies would look soft. Ask for a sourceSize with it.
    function photo(i) { const f = shots.length > 0 ? shots[i % shots.length] : null; return f ? Clipboard.address(f.bytes < 12e6 ? f.path : f.big) : ""; }
    readonly property string pictures: Config.session.pictures
    onPicturesChanged: if (present) looking.running = true
    Process {
        id: looking
        command: ["sh", "-c", 'find -L "$1" -type f \\( -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" -o -iname "*.webp" \\) -printf "%s\\t%p\\n" 2>/dev/null; echo; command ls "$2/thumbs-sm" 2>/dev/null', "sh", root.pictures.replace(/^~/, Quickshell.env("HOME")), Theme.cache]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n"), gap = lines.indexOf(""), have = new Set(lines.slice(gap + 1));
                root.files = lines.slice(0, gap).map(l => {
                    const at = l.indexOf("\t"), path = l.slice(at + 1), copy = path.split("/").pop().replace(/\.[^.]*$/, "") + ".webp", known = have.has(copy);
                    return { path: path, bytes: Number(l.slice(0, at)), small: known ? Theme.cache + "/thumbs-sm/" + copy : path, big: known ? Theme.cache + "/thumbs/" + copy : path };
                });
                const pool = root.files.filter(f => f.small !== f.path), next = pool.length >= 8 ? pool : root.files.filter(f => f.bytes < 8e6), out = [];
                while (out.length < 24 && next.length > 0) out.push(next.splice(Math.floor(Math.random() * next.length), 1)[0]);
                root.shots = out;
            }
        }
    }

    // ---- Worked out from the settings, for more than one page
    readonly property var output: Quickshell.screens.find(s => s.name === screen) ?? Quickshell.screens[0] ?? null
    readonly property real wide: output?.width ?? 1920
    readonly property real tall: output?.height ?? 1080
    readonly property string forTwo: {
        const w = Config.windows, across = wide - Sides.size(screen, "rail") - 2 * w.edge - w.between - 4 * w.border, down = tall - Sides.size(screen, "top") - 2 * w.edge - 2 * w.border;
        return (across * down / wide / tall * 100).toFixed(1) + "%";
    }
    function minute(time) { const [h, m] = String(time).split(":").map(Number); return ((h || 0) * 60 + (m || 0)) % 1440; }
    function clock(minute) { return Math.floor(minute / 60) + ":" + String(minute % 60).padStart(2, "0"); }
    function isNight(at) { const from = minute(Config.night.from), to = minute(Config.night.to); return from < to ? at >= from && at < to : at >= from || at < to; }

    // ---- What the shell itself costs, as a share of one processor core. Only read on the Motion page.
    property real cost: -1
    FileView { id: own; path: "/proc/self/stat"; blockAllReads: true }
    Timer {
        property var last: null
        interval: 1000; repeat: true; triggeredOnStart: true; running: root.open && root.page === 4
        onRunningChanged: if (running) { last = null; root.cost = -1; }
        onTriggered: {
            own.reload();
            const parts = own.text().replace(/^.*\) /, "").split(" "), now = { ticks: Number(parts[11]) + Number(parts[12]), time: Date.now() };
            if (last && now.time - last.time > 300) root.cost = (now.ticks - last.ticks) / (now.time - last.time) * 10;
            last = now;
        }
    }

    // ---- For the Changes page
    property var spares: []            // the backup programs that are missing
    property string versions: ""
    property int graphics: 0
    Process {
        id: facts
        command: ["sh", "-c", 'for p in waybar rofi hyprlock swaync wlogout; do command -v $p >/dev/null || printf "%s " $p; done; echo; qs --version | sed -n "1s/^[^0-9]*\\([0-9.]*[0-9]\\).*/\\1/p"; hyprctl version -j | grep -m 1 version | tr -dc "0-9."; echo; find "$1" -maxdepth 1 -name "*.svg" | wc -l', "sh", Quickshell.shellPath("theme/graphics")]
        stdout: StdioCollector { onStreamFinished: { const l = text.split("\n"); root.spares = l[0].trim().split(" ").filter(p => p); root.versions = "Quickshell " + l[1] + ", Hyprland " + l[2]; root.graphics = parseInt(l[3]) || 0; } }
    }

    // ---- Things outside the shell
    readonly property bool pretend: !!Quickshell.env("CYBERACME_STATE")
    function restart() { close(); start(["sh", "-c", "qs -c cyberacme kill; sleep .5; exec hyprctl dispatch \"hl.dsp.exec_cmd('~/.config/quickshell/cyberacme/bar.sh start')\""]); }
    function waybar() { close(); start([Quickshell.shellPath("bar.sh"), "swap"]); }
    function start(command) { if (pretend) console.log("would run: " + command.join(" ")); else Quickshell.execDetached(command); }
    // File dialogs are ordinary windows and would open underneath, so this makes way and comes back.
    property int back: -1
    function ask(what) {
        if (dialog.running) return;
        dialog.what = what; back = page;
        const home = Quickshell.env("HOME");
        dialog.command = what === "folder" ? ["zenity", "--file-selection", "--directory", "--title=Folder for pictures", "--filename=" + Config.session.pictures.replace(/^~/, home) + "/"]
            : what === "save" ? ["zenity", "--file-selection", "--save", "--title=Save a copy of your settings", "--filename=" + home + "/cyberacme-settings.json"]
            : what === "share" ? ["zenity", "--file-selection", "--save", "--title=Save this preset", "--filename=" + home + "/" + Presets.title(Presets.current).replace(/[^\w -]/g, "").toLowerCase().replace(/ /g, "-") + "-bars.json"]
            : what === "preset" ? ["zenity", "--file-selection", "--title=Preset to load", "--file-filter=Presets | *.json"]
            : ["zenity", "--file-selection", "--title=Settings to use", "--file-filter=Settings | *.json"];
        close(); dialog.running = true;
    }
    Process {
        id: dialog
        property string what: ""
        stdout: StdioCollector { id: answer }
        onExited: code => {
            const file = answer.text.replace(/\n$/, "");
            let said = "";
            if (code === 0 && file.startsWith("/")) {
                if (what === "folder") root.set("session.pictures", file.replace(new RegExp("^" + Quickshell.env("HOME")), "~"));
                else if (what === "save") copy.write(file);
                else if (what === "share") Presets.save(file);
                else if (what === "preset") said = Presets.load(file);
                else said = copy.use(file);
            }
            if (what === "share" || what === "preset") root.aim = "presets.saved";
            root.show(root.back); root.problem = said;
        }
    }
    FileView {
        id: copy
        blockLoading: true; printErrors: false
        function write(file) { path = file; setText(JSON.stringify(Object.assign({ version: Config.version }, Config.overrides), null, 2) + "\n"); }
        // Only what exists and is of the right kind. The rest goes back to the defaults, so it matches the copy.
        function use(file) {
            path = ""; path = file; reload(); waitForJob(); // or it still has the one before
            let data; try { data = JSON.parse(text()); } catch (error) { return "That file could not be read"; }
            if (typeof data !== "object" || data === null || Array.isArray(data) || !("version" in data)) return "That is not a copy of these settings";
            const pairs = Config.differing.map(p => [p, Config.initial(p)]).filter(p => data[p[0].split(".")[0]]?.[p[0].split(".")[1]] === undefined);
            for (const name in data) if (name in Config.defaults && typeof data[name] === "object") for (const key in data[name])
                if (key in Config.defaults[name] && Config.sameKind(data[name][key], Config.defaults[name][key])) pairs.push([name + "." + key, data[name][key]]);
            Config.setAll(pairs); return "";
        }
    }
}
