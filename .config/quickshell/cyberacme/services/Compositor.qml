pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.theme

// Gives Hyprland's quiet borders a tint of the wallpaper. The rest of its look is in appearance.lua.
Singleton {
    id: root
    readonly property string line: Theme.mix(Theme.line, Theme.accent, 0.22).toString().slice(-6)
    onLineChanged: soon.restart()
    Component.onCompleted: soon.restart()
    // After the shell's own colours have settled.
    Timer { id: soon; interval: 700; onTriggered: { if (tell.running) return restart(); tell.running = true; } }
    Process { id: tell; command: ["hyprctl", "eval", `if CYBERACME_LINE then CYBERACME_LINE("rgb(${root.line})") end`] }
    Connections { target: Hyprland; function onRawEvent(event) { if (event.name === "configreloaded") soon.restart(); } }
}
