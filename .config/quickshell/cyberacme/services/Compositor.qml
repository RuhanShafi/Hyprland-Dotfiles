pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.config
import qs.theme

// Gives Hyprland the shell's colours for borders and groups, and the window look from the settings.
// appearance.lua has the same look, for when the shell is not running, so nothing is sent until you change it.
Singleton {
    id: root
    readonly property string line: (Config.windows.tint ? Theme.mix(Theme.line, Theme.accent, 0.22) : Theme.line).toString().slice(-6)
    onLineChanged: soon.restart()
    readonly property string colours: {
        const c = v => `"rgb(${v.toString().slice(-6)})"`, acid = c(Theme.acid), bone = c(Theme.bone), ink = c(Theme.ink);
        return `hl.config({ general = { col = { active_border = ${acid}, nogroup_border_active = ${c(Theme.signal)} } }, group = { col = { border_active = ${acid}, border_locked_active = ${bone} }, `
            + `groupbar = { text_color = ${c(Theme.on(Theme.acid))}, text_color_inactive = ${bone}, text_color_locked_active = ${ink}, text_color_locked_inactive = ${bone}, col = { active = ${acid}, locked_active = ${bone} } } }, misc = { background_color = ${ink} } })`;
    }
    onColoursChanged: soon.restart()
    Component.onCompleted: { soon.restart(); if (Config.differing.some(p => p.startsWith("windows."))) { touched = true; look.restart(); } }
    // After the shell's own colours have settled.
    Timer { id: soon; interval: 700; onTriggered: { if (tell.running) return restart(); tell.running = true; } }
    Process { id: tell; command: ["hyprctl", "eval", `if CYBERACME_LINE then CYBERACME_LINE("rgb(${root.line})") end ${root.colours}`] }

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
