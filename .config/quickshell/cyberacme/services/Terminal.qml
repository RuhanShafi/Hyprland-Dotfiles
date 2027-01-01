pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.theme

// Gives Kitty the shell's colours: it reads this file after its own, and is told to read it again
// whenever they change. Red, green and yellow stay as in kitty.conf, so errors look like errors, unless a scheme has its own.
Singleton {
    id: root
    readonly property string text: {
        if (!Config.colours.terminal) return "# The shell's colours are switched off, so kitty.conf decides.\n";
        const tint = (base, colour, share) => Theme.readable(Theme.mix(base, colour, share)), bright = c => Theme.mix(c, "#FFFFFF", 0.25);
        const blue = Theme.mix("#5A98D6", Theme.accent, 0.25), magenta = tint("#C48AB9", Theme.music, 0.4), cyan = tint("#7FC4B8", Theme.music, 0.3);
        const own = Theme.from === "scheme" ? Theme.scheme.terminal ?? null : null;
        const line = Theme.mix(Theme.line, Theme.accent, 0.22);
        const colours = {
            foreground: Theme.bone, background: own ? Theme.panel : Theme.mix(Theme.ink, Theme.panel, 0.5),
            cursor: Theme.acid, cursor_text_color: Theme.ink, active_border_color: Theme.acid, active_tab_background: Theme.acid, active_tab_foreground: Theme.on(Theme.acid), inactive_tab_foreground: Theme.bone,
            selection_background: Theme.accent, selection_foreground: Theme.on(Theme.accent), url_color: Theme.accent,
            inactive_border_color: line, tab_bar_background: Theme.ink, inactive_tab_background: Theme.tile,
            mark1_background: Theme.accent, mark2_background: Theme.music,
            color4: half(blue), color12: Theme.readable(bright(blue)), color5: magenta, color13: bright(magenta), color6: cyan, color14: bright(cyan)
        };
        // The prompt writes on colour 4, so that one is always a little darker than the scheme's.
        if (own) own.forEach((c, i) => colours["color" + i] = i === 4 ? half(Qt.color(c)) : Qt.color(c));
        return "# Written by the CyberAcme shell (services/Terminal.qml). Changes here are lost.\n"
            + Object.keys(colours).map(k => k + " #" + colours[k].toString().slice(-6)).join("\n") + "\n";
    }
    // Half way between light and dark: the prompt puts light text on it, and folders are written in it.
    function half(c) {
        for (let i = 0; i < 40 && Theme.contrast(c, Theme.ink) > 5.7; i++) c = Theme.mix(c, Theme.ink, 0.04);
        for (let i = 0; i < 40 && Theme.contrast(c, Theme.ink) < 5.4; i++) c = Theme.mix(c, "#FFFFFF", 0.04);
        return c;
    }
    onTextChanged: soon.restart()
    Component.onCompleted: soon.restart()
    // After the shell's own colours have settled.
    Timer { id: soon; interval: 700; onTriggered: if (file.text() !== root.text) file.setText(root.text) }
    FileView {
        id: file
        path: Config.folder + "/kitty.conf"; blockLoading: true; printErrors: false
        onSaved: if (Quickshell.env("CYBERACME_STATE") === null || Quickshell.env("CYBERACME_STATE") === "") Quickshell.execDetached(["pkill", "-USR1", "-x", "kitty"])
    }
}
