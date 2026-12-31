import QtQuick
import Quickshell
import Quickshell.Io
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

// CyberAcme shell. Plan: assets/plans/cyberacme-shell.md
ShellRoot {
    id: root
    property bool bars: true

    // Singletons start on first use, so start these at launch.
    readonly property var start: [Config.version, Theme.accent, Graphics.names.length, Registry.items,
        Workspaces.all.length, Switching.target, Audio.ready, Power.present, BluetoothInfo.present, Notifications.count, Caps.on, Awake.on,
        SystemStats.cpu, Network.online, Weather.fresh, Media.present, Spectrum.bars,
        Brightness.present, KeyboardLight.present, Microphone.ready, NightLight.on, PowerMode.current, Session.open, Overview.open, Shortcuts.open, Clipboard.open, Launcher.open, Blocks.last, Compositor.line, Terminal.text]

    Variants {
        model: root.bars ? Quickshell.screens : []
        Scope {
            id: screen
            required property var modelData
            Reserve { id: reserve; screen: screen.modelData; side: true; size: Config.bar.railSize }
            Rail { id: leftBar; screen: screen.modelData }
            // After the rail has its space, so that this starts beside it.
            TopBar { id: topBar; screen: screen.modelData; visible: reserve.backingWindowVisible }
            Variants {
                model: Object.keys(Popouts.panels)
                LazyLoader {
                    id: slot
                    required property string modelData
                    readonly property var output: screen.modelData
                    active: Popouts.isPresent(modelData, screen.modelData.name)
                    Popout { name: slot.modelData; screen: slot.output; bars: [leftBar, topBar] }
                }
            }
            LazyLoader {
                active: Popouts.isPresent("tray", screen.modelData.name)
                TrayPopout { rail: leftBar }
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
    LazyLoader { active: Overview.present; Spaces.Overview { screen: Quickshell.screens.find(s => s.name === Overview.screen) ?? null } }
    LazyLoader { active: Shortcuts.present; Keyboard.Shortcuts { screen: Quickshell.screens.find(s => s.name === Shortcuts.screen) ?? null } }
    LazyLoader { active: Clipboard.present; Copies.Clipboard { screen: Quickshell.screens.find(s => s.name === Clipboard.screen) ?? null } }
    LazyLoader { active: Launcher.present; Opening.Launcher { screen: Quickshell.screens.find(s => s.name === Launcher.screen) ?? null } }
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
    IpcHandler { target: "bars"; function toggle(): void { root.bars = !root.bars; } }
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
    IpcHandler { target: "overview"; function next(): void { Overview.next(1); } function close(): void { Overview.leave(); } }
    IpcHandler { target: "shortcuts"; function toggle(): void { Shortcuts.toggle(); } function close(): void { Shortcuts.close(); } }
    IpcHandler { target: "clipboard"; function toggle(): void { Clipboard.toggle(); } function close(): void { Clipboard.close(); } function clear(): void { Clipboard.clear(); } function count(): int { return Clipboard.all.length; } }
    IpcHandler { target: "launcher"; function toggle(): void { Launcher.toggle(); } function close(): void { Launcher.close(); } }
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
    IpcHandler { target: "osd"; function screenshot(file: string): void { Osd.show("screenshot", { file: file }); } }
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
