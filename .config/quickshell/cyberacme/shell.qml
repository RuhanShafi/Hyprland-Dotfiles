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

// CyberAcme shell. Plan: assets/plans/cyberacme-shell.md
ShellRoot {
    id: root
    property bool bars: true

    // Singletons start on first use, so start these at launch.
    readonly property var start: [Config.version, Theme.accent, Graphics.names.length, Registry.items,
        Workspaces.all.length, Switching.target, Audio.ready, Power.present, BluetoothInfo.present, Notifications.count, Caps.on, Awake.on,
        SystemStats.cpu, Network.online, Weather.fresh, Media.present, Spectrum.bars,
        Brightness.present, KeyboardLight.present, Microphone.ready, NightLight.on, PowerMode.current]

    Variants {
        model: root.bars ? Quickshell.screens : []
        Scope {
            id: screen
            required property var modelData
            Reserve { id: reserve; screen: screen.modelData; side: true; size: Config.bar.railSize }
            Rail { id: leftBar; screen: screen.modelData }
            // After the rail has its space, so that this starts beside it.
            TopBar { screen: screen.modelData; visible: reserve.backingWindowVisible }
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

    Variants {
        model: Quickshell.screens
        Moves.Transition { required property var modelData; screen: modelData; output: modelData.name }
    }

    LazyLoader { id: gallery; Gallery { onVisibleChanged: if (!visible) gallery.active = false } }

    IpcHandler { target: "gallery"; function toggle(): void { gallery.active = !gallery.active; } }
    IpcHandler { target: "bars"; function toggle(): void { root.bars = !root.bars; } }
    IpcHandler { target: "awake"; function toggle(): void { Awake.toggle(); } }
    IpcHandler { target: "night"; function toggle(): void { NightLight.toggle(); } }
    IpcHandler { target: "power"; function next(): void { PowerMode.next(); } }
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
