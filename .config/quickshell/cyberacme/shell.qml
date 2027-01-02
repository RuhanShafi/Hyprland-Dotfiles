import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.theme
import qs.config
import qs.services
import qs.modules.bar
import qs.modules.popouts
import qs.modules.gallery
import qs.modules.osd as Displays
import qs.modules.transition as Moves
import qs.modules.nowplaying as Cards
import qs.modules.notifications as Notices
import qs.modules.session as Leaving
import qs.modules.overview as Spaces
import qs.modules.shortcuts as Keyboard
import qs.modules.clipboard as Copies
import qs.modules.launcher as Opening
import qs.modules.settings as Setup
import qs.modules.standby as Resting

// CyberAcme shell. Plan: assets/plans/cyberacme-shell.md
ShellRoot {
    id: root
    property bool bars: true
    Binding { target: Popouts; property: "ready"; value: root.bars }

    // Singletons start on first use, so start these at launch.
    readonly property var start: [Config.version, Theme.accent, Graphics.names.length, Registry.items, Bars.away, Presets.current, Own.names,
        Workspaces.all.length, Switching.target, Audio.ready, Power.present, BluetoothInfo.present, Notifications.count, Caps.on, Awake.on,
        SystemStats.cpu, Network.online, Weather.fresh, Media.present, Spectrum.bars,
        Brightness.present, KeyboardLight.present, Microphone.ready, NightLight.on, PowerMode.current, Session.open, Overview.open, Shortcuts.open, Clipboard.open, Launcher.open, Settings.open, Timers.nightFile, Agenda.present, Blocks.last, Compositor.line, Terminal.text, AppColours.text, Palette.used, Standby.open, Focus.kept]
    Binding { target: Focus; property: "announces"; value: true }

    Variants {
        model: root.bars ? Quickshell.screens : []
        Scope {
            id: screen
            required property var modelData
            readonly property string output: modelData.name
            readonly property string railAt: Sides.of(output, "rail")
            readonly property string topAt: Sides.of(output, "top")
            Reserve { screen: screen.modelData; edge: screen.railAt === "right" ? "right" : "left"; size: Bars.hides ? 0 : Sides.size(screen.output, "rail") }
            Reserve { screen: screen.modelData; edge: screen.topAt === "bottom" ? "bottom" : "top"; size: Bars.hides ? 0 : Sides.size(screen.output, "top") }
            // Made anew on another edge, so that it builds itself up there.
            LazyLoader { id: railSlot; readonly property var output: screen.modelData; readonly property string at: screen.railAt; active: at !== "off" && !screen.moving; Rail { screen: railSlot.output; edge: railSlot.at } }
            LazyLoader { id: topSlot; readonly property var output: screen.modelData; readonly property string at: screen.topAt; active: at !== "off" && !screen.moving; TopBar { screen: topSlot.output; edge: topSlot.at } }
            property bool moving: false
            onRailAtChanged: { Popouts.close(); moving = true; moved.restart(); }
            onTopAtChanged: { Popouts.close(); moving = true; moved.restart(); }
            Timer { id: moved; interval: 30; onTriggered: screen.moving = false }
            Variants {
                model: Object.keys(Popouts.panels)
                LazyLoader {
                    id: slot
                    required property string modelData
                    readonly property var output: screen.modelData
                    active: Popouts.isPresent(modelData, screen.modelData.name)
                    Popout { name: slot.modelData; screen: slot.output; bars: [railSlot.item, topSlot.item].filter(b => b) }
                }
            }
        }
    }

    Displays.Triggers {}
    LazyLoader {
        active: Osd.present
        Displays.Osd { screen: Quickshell.screens.find(s => s.name === Osd.screen) ?? null }
    }

    LazyLoader {
        active: Notifications.popups.length > 0
        Notices.Popups { screen: Quickshell.screens.find(s => s.name === Notifications.screen) ?? null }
    }
    LazyLoader { active: Session.present; Leaving.Session { screen: Quickshell.screens.find(s => s.name === Session.screen) ?? null } }
    LazyLoader { active: Overview.present && Overview.view === "stack"; Spaces.Overview { screen: Quickshell.screens.find(s => s.name === Overview.screen) ?? null } }
    LazyLoader { active: Overview.present && Overview.view !== "stack"; Spaces.Flip { screen: Quickshell.screens.find(s => s.name === Overview.screen) ?? null } }
    LazyLoader { active: Shortcuts.present; Keyboard.Shortcuts { screen: Quickshell.screens.find(s => s.name === Shortcuts.screen) ?? null } }
    LazyLoader { active: Clipboard.present; Copies.Clipboard { screen: Quickshell.screens.find(s => s.name === Clipboard.screen) ?? null } }
    LazyLoader { active: Launcher.present; Opening.Launcher { screen: Quickshell.screens.find(s => s.name === Launcher.screen) ?? null } }
    LazyLoader { active: Settings.present; Setup.Settings { screen: Quickshell.screens.find(s => s.name === Settings.screen) ?? null } }
    Variants { model: Quickshell.screens.filter(s => Standby.present && Standby.screens.includes(s.name)); Resting.Standby { required property var modelData; screen: modelData } }
    LazyLoader { active: NowPlaying.present; Cards.NowPlaying { screen: Quickshell.screens.find(s => s.name === NowPlaying.screen) ?? null } }

    Variants {
        model: Quickshell.screens
        Moves.Transition { required property var modelData; screen: modelData; output: modelData.name }
    }
    Variants {
        model: Quickshell.screens
        Moves.Windows { required property var modelData; screen: modelData; output: modelData.name }
    }

    LazyLoader { id: gallery; Gallery { onVisibleChanged: if (!visible) gallery.active = false } }

    IpcHandler { target: "gallery"; function toggle(): void { gallery.active = !gallery.active; } }
    // Example: ipc call popout toggle volume
    IpcHandler { target: "popout"; function toggle(name: string): bool { return Popouts.openFrom(name); } function close(): void { Popouts.close(); } }
    // The media keys, so that they control the player the bar shows.
    IpcHandler {
        target: "media"
        function toggle(): void { if (Media.steady) Media.toggle(); }
        function next(): void { if (Media.steady) Media.skip(1); }
        function previous(): void { if (Media.steady) Media.skip(-1); }
        function seek(seconds: int): void { if (Media.steady) Media.seek(seconds); }
        // The name playerctl knows it by, for the lock screen.
        function player(): string { return (Media.player?.dbusName ?? "").replace("org.mpris.MediaPlayer2.", ""); }
    }
    IpcHandler { target: "cover"; function toggle(): bool { return Media.setCoverEffect(!Media.coverEffect); } }
    IpcHandler { target: "nowplaying"; function toggle(): bool { return NowPlaying.set(!NowPlaying.on); } }
    IpcHandler { target: "bars"
        function toggle(): void { root.bars = !root.bars; }
        // Examples: ipc call bars put eDP-1 top bottom, or DP-1 rail off
        function put(screen: string, bar: string, where: string): bool { return Sides.put(screen, bar, where); }
        // The same for one profile: ipc call bars putin docked eDP-1 rail right, or alone
        function putin(which: string, screen: string, bar: string, where: string): bool { return Sides.put(screen, bar, where, which); }
        function profile(): string { return Sides.profile; }
        // Whole bars: ipc call bars preset Work, bars presets, or bars save to keep these as a new one.
        function preset(name: string): bool { const id = Presets.named(name); return id !== "" && Presets.use(id); }
        function presets(): string { return Presets.names.map(n => Presets.title(n) + (n === Presets.current ? " (in use)" : "")).join("\n"); }
        function save(name: string): bool { const id = Presets.keep(); return id !== "" && (name === "" || Presets.rename(id, name) || true); }
        // As a file, and back as a new preset. "" means it went well.
        function write(file: string): void { Presets.save(file); }
        function read(file: string): string { return Presets.load(file); }
        // occasion: monitor, game, battery, low, else or never
        function when(name: string, occasion: string): bool { const id = Presets.named(name); return id !== "" && Presets.whens.some(w => w[1] === occasion) && Presets.give(id, "when", occasion); }
        // Bars of its own for a screen, or the same as the others: ipc call bars own DP-1 true
        function own(screen: string, yes: bool): bool { return Bars.separate(screen, yes); }
        function copy(from: string, to: string): bool { return Bars.copy(from, to); }
        // Which screen the ones below are about. Without it, the last one you changed.
        function screen(name: string): void { Bars.screen = name; }
        // What is on them. Places are top, rail, drawer, a group such as group:1, or "" for put away.
        function list(): string { return ["top", "rail"].map(b => b + ": " + Bars.list(b).join(", ")).concat(Bars.groups.map(g => g + " (" + Widgets.get(g, "style") + "): " + Bars.members(g).join(", ")), Bars.drawer ? ["drawer: " + Bars.members("drawer").join(", ")] : [], "put away: " + Bars.away.join(", ")).join("\n"); }
        // Examples: ipc call bars move clock rail 0, or move volume "" 0. The place counts from 0, and -1 is the end.
        function move(name: string, to: string, at: int): bool { return Bars.move(name, Bars.place(name), to, at < 0 ? undefined : at) !== ""; }
        // A new group, line or gap, or the wallpaper: ipc call bars add gap top 0. Gives back its name.
        function add(what: string, to: string, at: int): string { return Bars.move(what, "", to, at < 0 ? undefined : at); }
        // Where the vertical bars have their menu and bell. The lock screen asks.
        function spots(): string { return JSON.stringify(Sides.spots); }
    }
    // The lock screen without the lock. It never asks for a password, and never hides that it is not locked.
    IpcHandler { target: "standby"; function toggle(): void { Standby.toggle(); } function close(): void { Standby.close(); } function picture(): void { Standby.change(); } }
    // The timer: start, pause or go on, start over, or start one of any length
    IpcHandler { target: "focus"; function toggle(): void { Focus.toggle(); } function reset(): void { Focus.reset(); } function start(minutes: int): void { Focus.start(minutes); } function left(): string { return Focus.text; } }
    // For the lock screen
    IpcHandler { target: "switches"; function state(): string { return JSON.stringify(Switches.list); } function flip(name: string): void { Switches.flip(name); } }
    // The server you opened last, in the browser
    IpcHandler { target: "servers"; function open(): bool { return Servers.visitLast(); } function count(): int { return Servers.count; } }
    IpcHandler { target: "awake"; function toggle(): void { Awake.toggle(); } }
    IpcHandler { target: "night"; function toggle(): void { NightLight.toggle(); } }
    IpcHandler { target: "power"; function next(): void { PowerMode.next(); } }
    IpcHandler {
        target: "notifications"
        function toggle(): bool { return Popouts.openFrom("notifications"); }
        function clear(): void { Notifications.clear(); }
        function hide(): void { Notifications.hidePopups(); }
        function count(): int { return Notifications.count; }
    }
    IpcHandler { target: "session"; function toggle(): void { Session.toggle(); } function close(): void { Session.close(); } }
    // Straight from Hyprland's keys (keybinds.lua), so that it is known when they are let go.
    // Examples: ipc call menus edit calendar, ipc call menus size calendar month half, ipc call menus put battery history,
    // ipc call menus move calendar timer 2 date (into the second column, above date), ipc call menus reset calendar
    IpcHandler {
        target: "menus"
        function edit(name: string): bool { return Menus.edit(name); }
        function done(): void { Menus.editing = ""; }
        function list(name: string): string {
            const s = Menus.shapes[name];
            return s ? s.cols.map((ids, c) => (s.cols.length > 1 ? "column " + (c + 1) + ": " : "") + ids.map(id => id + " (" + s.size[id] + ")").join(", ")).join("\n") + (s.away.length > 0 ? "\nput away: " + s.away.join(", ") : "") : Object.keys(Menus.all).join(", ");
        }
        function move(name: string, id: string, column: int, before: string): bool { const s = Menus.shapes[name]; return Menus.has(name, id) && s.cols[column - 1] !== undefined && Menus.arrange(name, Menus.placed(s.cols, id, column - 1, before)); }
        function size(name: string, id: string, size: string): bool { return Menus.resize(name, id, size); }
        function put(name: string, id: string): bool { return Menus.putAway(name, id); }
        function bring(name: string, id: string): bool { return Menus.bringBack(name, id); }
        function set(name: string, id: string, key: string, value: string): bool {
            const o = Menus.option(name, id, key);
            return o !== null && Menus.set(name, id, key, o.choices ? o.choices.find(c => c[0] === value || String(c[1]) === value)?.[1] : value);
        }
        function reset(name: string): bool { return Menus.reset(name); }
    }
    Variants { model: [1, 2, 3, 4, 5, 6]; Scope { id: f; required property int modelData; GlobalShortcut { appid: "cyberacme"; name: "preset" + f.modelData; description: "Super + F" + f.modelData; onPressed: Presets.byKey(f.modelData) } } }
    GlobalShortcut { appid: "cyberacme"; name: "edit"; description: "Super + right click on a widget"; onPressed: Widgets.edit(Widgets.under) }
    // Widgets you made: ipc call own add, own run own:1, own says own:1. What it runs is set like any other: widgets set own:1 command date
    IpcHandler { target: "own"; function add(): string { return Own.make(); } function run(name: string): void { Own.run(name); } function says(name: string): string { return JSON.stringify(Own.of(name)); } function remove(name: string): bool { return Own.names.includes(name) && Own.remove(name); } }
    IpcHandler {
        target: "widgets"
        // Examples: ipc call widgets edit clock, ipc call widgets set clock look time, ipc call widgets reset clock
        function edit(name: string): bool { return Widgets.editNamed(name); }
        function options(name: string): string { return Object.entries(Widgets.defs[Registry.kind(name)] ?? {}).map(([k, d]) => k + " = " + JSON.stringify(Widgets.get(name, k)) + (d.options ? "   (" + d.options.map(o => o[1]).join(", ") + ")" : "")).join("\n"); }
        function set(name: string, key: string, value: string): bool {
            if (!Widgets.def(name, key)) return false;
            const words = Widgets.def(name, key).options?.find(o => String(o[1]) === value);
            if (words) return Widgets.set(name, key, words[1]);
            try { if (typeof Widgets.get(name, key) !== "string") return Widgets.set(name, key, JSON.parse(value)); } catch (error) { return false; }
            return Widgets.set(name, key, value);
        }
        function reset(name: string): void { if (Widgets.about(name)) Widgets.resetAll(name); }
    }
    GlobalShortcut { appid: "cyberacme"; name: "overview"; description: "Super + Tab"; onPressed: Overview.press(1); onReleased: Overview.release("tab") }
    GlobalShortcut { appid: "cyberacme"; name: "overview-super"; description: "Super let go"; onReleased: Overview.release("mod") }
    IpcHandler { target: "overview"; function next(): void { Overview.next(1); } function previous(): void { Overview.next(-1); }
        // Example: ipc call overview view windows
        function view(name: string): string { if (!["stack", "workspaces", "windows"].includes(name)) return "One of: stack, workspaces, windows"; Settings.set("overview.view", name); return name; }
        function close(): void { Overview.leave(); } }
    IpcHandler { target: "shortcuts"; function toggle(): void { Shortcuts.toggle(); } function close(): void { Shortcuts.close(); } }
    IpcHandler { target: "clipboard"; function toggle(): void { Clipboard.toggle(); } function close(): void { Clipboard.close(); } function clear(): void { Clipboard.clear(); } function count(): int { return Clipboard.all.length; } }
    IpcHandler { target: "launcher"; function toggle(): void { Launcher.toggle(); } function close(): void { Launcher.close(); } }
    IpcHandler {
        target: "settings"
        // Example: ipc call settings open Motion
        function toggle(): void { Settings.toggle(); }
        function open(page: string): void { Settings.show(Settings.pages.findIndex(p => p.name.toLowerCase() === page.toLowerCase())); }
        function find(text: string): void { Settings.show(-1); Settings.search(text); }
        function turn(by: int): void { if (Settings.open) Settings.turn(by); }
        function undo(): void { Config.undo(); }
        function close(): void { Settings.close(); }
    }
    IpcHandler {
        target: "colours"
        // Examples: ipc call colours scheme catppuccin-mocha, ipc call colours style vibrant, ipc call colours start "#7FC4B8"
        function wallpaper(): void { Settings.set("colours.from", "wallpaper"); }
        function scheme(name: string): string { const ids = Schemes.list.map(s => s.id); if (!ids.includes(name)) return "One of: " + ids.join(", "); Config.setAll([["colours.from", "scheme"], ["colours.scheme", name]]); return name; }
        function style(name: string): string { const ids = ["skwd"].concat(Settings.styles.map(s => s[0])); if (!ids.includes(name)) return "One of: " + ids.join(", "); Settings.set("colours.style", name); return name; }
        function start(colour: string): string { if (!Schemes.valid(colour)) return "A colour looks like #7FC4B8"; Config.setAll([["colours.from", "colour"], ["colours.colour", colour.toUpperCase()]]); return colour; }
    }
    // The volume keys, so that they follow the step in the settings.
    IpcHandler { target: "volume"; function up(): void { Audio.step(1); } function down(): void { Audio.step(-1); } }
    IpcHandler {
        target: "calendar"
        // Example: ipc call calendar add "lunch with Sarah tomorrow 1pm"
        function toggle(): bool { Agenda.picked = ""; return Popouts.openFrom("calendar"); }
        function open(day: string): void { Agenda.show(/^\d{4}-\d\d-\d\d$/.test(day) ? day : Agenda.today); }
        function add(text: string): void { Agenda.add(text, false); }
        function sync(): void { Agenda.sync(); }
        function next(): string { return Agenda.next ? Agenda.when(Agenda.next) + " " + Agenda.next.title : ""; }
    }
    IpcHandler { target: "silence"; function toggle(): void { Notifications.toggleSilence(); } }
    IpcHandler { target: "microphone"; function mute(): bool { return Microphone.toggleMute(); } }
    IpcHandler {
        target: "brightness"
        function up(): bool { return Brightness.step(1); }
        function down(): bool { return Brightness.step(-1); }
        function set(percent: int): bool { return Brightness.set(percent); }
        function get(): int { Brightness.read(); return Brightness.percent; }
    }
    IpcHandler { target: "keylight"; function up(): bool { return KeyboardLight.step(1); } function down(): bool { return KeyboardLight.step(-1); } }
    IpcHandler {
        target: "osd"
        function screenshot(file: string): void { Osd.show("screenshot", { file: file }); }
        // How solid a window just became, in percent. The shortcuts in keybinds.lua send it.
        function opacity(level: int, app: string): void { Osd.show("opacity", { level: level, name: Apps.brief(Apps.title(app)) }); }
    }
    IpcHandler {
        target: "config"
        // Example: ipc call config set volume.step 10
        function set(name: string, value: string): bool {
            try { return Config.set(name, JSON.parse(value)); } catch (error) { return Config.set(name, value); }
        }
        function get(name: string): string { return JSON.stringify(Config.section(name)); }
        function problem(): string { return Config.problem; }
    }
}
