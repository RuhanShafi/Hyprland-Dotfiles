pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.config
import qs.theme

// Gives Hyprland's quiet borders a tint of the wallpaper, and the window look from the settings.
// appearance.lua has the same look, for when the shell is not running, so nothing is sent until you change it.
Singleton {
    id: root
    readonly property string line: (Config.windows.tint ? Theme.mix(Theme.line, Theme.accent, 0.22) : Theme.line).toString().slice(-6)
    onLineChanged: soon.restart()
    Component.onCompleted: { soon.restart(); if (Config.differing.some(p => p.startsWith("windows."))) { touched = true; look.restart(); } }
    // After the shell's own colours have settled.
    Timer { id: soon; interval: 700; onTriggered: { if (tell.running) return restart(); tell.running = true; } }
    Process { id: tell; command: ["hyprctl", "eval", `if CYBERACME_LINE then CYBERACME_LINE("rgb(${root.line})") end`] }

    property bool touched: false
    readonly property string windows: {
        const w = Config.windows, whole = (v, most) => Math.max(0, Math.min(most, Math.round(v))), share = v => (Math.max(30, Math.min(100, v)) / 100).toFixed(2);
        return `hl.config({ general = { gaps_out = ${whole(w.edge, 60)}, gaps_in = ${whole(w.between / 2, 30)}, border_size = ${whole(w.border, 12)} }, decoration = { `
            + `rounding = ${w.corners === "square" ? 0 : whole(w.corner, 60)}, rounding_power = ${w.corners === "round" ? "2.0" : "1.0"}, active_opacity = ${share(w.active)}, inactive_opacity = ${share(w.others)}, `
            + `shadow = { enabled = ${w.shadow} }, blur = { enabled = ${w.blur > 0}, size = ${Math.max(1, whole(w.blur, 20))} } } })`;
    }
    Connections { target: Config; function onWindowsTextChanged() { root.touched = true; look.restart(); } }
    Timer { id: look; interval: 60; onTriggered: { if (shape.running) return restart(); shape.command = ["hyprctl", "eval", root.windows]; shape.running = true; } }
    Process { id: shape }
    Connections { target: Hyprland; function onRawEvent(event) { if (event.name === "configreloaded") { soon.restart(); if (root.touched) look.restart(); } } }
}
