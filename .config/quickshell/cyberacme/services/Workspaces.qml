pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland

// Workspaces with windows, or in view, for each monitor. All ten always exist in Hyprland.
Singleton {
    id: root
    readonly property int perMonitor: 10
    readonly property var all: Hyprland.workspaces.values

    // With `least`, also the first so many without windows.
    function shown(monitor, least) {
        if (!monitor) return [];
        return all.filter(w => w.id > 0 && w.monitor?.name === monitor.name && (w.toplevels.values.length > 0 || w.active || label(w) <= (least ?? 0)))
            .sort((a, b) => a.id - b.id);
    }
    // The number on the key: 11 to 20 on a second monitor are also 1 to 10.
    function label(workspace) { return (workspace.id - 1) % perMonitor + 1; }

    function go(workspace) { Switching.to(workspace.id); }
    function step(monitor, by, least) {
        const list = shown(monitor, least), at = list.findIndex(w => w.active);
        if (list.length > 1 && at >= 0) go(list[(at + by + list.length) % list.length]);
    }

    // Window shapes within a workspace, from 0 to 1. The last used window is `main`.
    function windows(workspace) {
        const list = workspace.toplevels.values.map(t => t.lastIpcObject).filter(w => w?.at && w?.size && w.size[0] > 0);
        if (list.length === 0) return [];
        const full = list.find(w => w.fullscreen > 0);
        if (full) return [{ x: 0, y: 0, w: 1, h: 1, main: true, floating: false, app: full.class }];
        const tiled = list.filter(w => !w.floating), base = tiled.length > 0 ? tiled : list;
        const left = Math.min(...base.map(w => w.at[0])), top = Math.min(...base.map(w => w.at[1]));
        const width = Math.max(...base.map(w => w.at[0] + w.size[0])) - left;
        const height = Math.max(...base.map(w => w.at[1] + w.size[1])) - top;
        const latest = Math.min(...list.map(w => w.focusHistoryID));
        const fit = v => Math.max(0, Math.min(1, v));
        return list.sort((a, b) => a.floating - b.floating).map(w => {
            const x = fit((w.at[0] - left) / width), y = fit((w.at[1] - top) / height);
            return { x: x, y: y, w: fit((w.at[0] + w.size[0] - left) / width) - x, h: fit((w.at[1] + w.size[1] - top) / height) - y,
                main: w.focusHistoryID === latest, floating: w.floating, app: w.class };
        });
    }

    // Shapes are only updated on request. Asking during startup breaks workspace ids, so wait first.
    property bool ready: false
    Timer { interval: 1500; running: true; onTriggered: { root.ready = true; Hyprland.refreshToplevels(); } }
    Timer { id: soon; interval: 120; onTriggered: if (root.ready) Hyprland.refreshToplevels() }
    readonly property var watched: ["openwindow", "closewindow", "movewindowv2", "changefloatingmode", "fullscreen", "activewindowv2", "workspacev2", "togglegroup", "monitoraddedv2", "monitorremovedv2"]
    Connections {
        target: Hyprland
        function onRawEvent(event) { if (root.watched.includes(event.name)) soon.restart(); }
    }
}
