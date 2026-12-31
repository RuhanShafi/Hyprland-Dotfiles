import QtQuick
import Quickshell
import Quickshell.Io
import qs.theme
import qs.config
import qs.services
import qs.modules.bar
import qs.modules.popouts
import qs.modules.gallery

// CyberAcme shell. Plan: assets/plans/cyberacme-shell.md
ShellRoot {
    id: root
    property bool bars: true

    // Singletons start on first use, so start these at launch.
    readonly property var start: [Config.version, Theme.accent, Graphics.names.length, Registry.items,
        Workspaces.all.length, Audio.ready, Power.present, BluetoothInfo.present, Notifications.count, Caps.on, Awake.on,
        SystemStats.cpu, Network.online, Weather.fresh, Media.present, Spectrum.bars]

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
                active: Popouts.isOpen("tray", screen.modelData.name)
                TrayPopout { rail: leftBar }
            }
        }
    }

    LazyLoader { id: gallery; Gallery { onVisibleChanged: if (!visible) gallery.active = false } }

    IpcHandler { target: "gallery"; function toggle(): void { gallery.active = !gallery.active; } }
    IpcHandler { target: "bars"; function toggle(): void { root.bars = !root.bars; } }
    IpcHandler { target: "awake"; function toggle(): void { Awake.toggle(); } }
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
