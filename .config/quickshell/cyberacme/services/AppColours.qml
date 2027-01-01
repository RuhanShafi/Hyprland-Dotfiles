pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.theme

// Gives GTK and Qt apps the shell's colours, and its font. scripts/apps.py writes their files and tells open apps.
// Apps made with libadwaita read theirs only when they start.
Singleton {
    id: root
    readonly property string text: {
        if (!Config.colours.apps) return "";
        const hex = c => "#" + String(Qt.color(c)).slice(-6), colours = {};
        for (const role of Schemes.roles) colours[role] = hex(Theme[role]);
        const own = Theme.from === "scheme" ? Theme.scheme.terminal ?? null : null;
        const tint = (base, colour, share) => Theme.readable(Theme.mix(base, colour, share));
        const code = own ? { red: own[1], green: own[2], yellow: own[3], blue: own[4], magenta: own[5], cyan: own[6] }
            : { red: "#FF5A36", green: "#A9D14B", yellow: "#E8B84A", blue: tint("#5A98D6", Theme.accent, 0.25), magenta: tint("#C48AB9", Theme.music, 0.4), cyan: tint("#7FC4B8", Theme.music, 0.3) };
        for (const k in code) code[k] = hex(code[k]);
        return JSON.stringify({ colours: colours, positive: colours.acid, neutral: code.yellow, onAccent: hex(Theme.on(Theme.accent)), code: code, font: Config.colours.appsFont ? Theme.text : "" });
    }
    onTextChanged: soon.restart()
    Component.onCompleted: soon.restart()
    // After the colours have settled: every app redraws for each change.
    Timer { id: soon; interval: 1200; onTriggered: { if (make.running) { make.again = true; return; } make.again = false; make.command = [Quickshell.shellPath("scripts/apps.py")].concat(root.text === "" ? ["off"] : ["on", root.text]); make.running = true; } }
    Process {
        id: make
        property bool again: false
        stderr: StdioCollector { id: complaint }
        onExited: code => { if (again) soon.restart(); if (code !== 0) console.warn("Apps did not get the colours:", complaint.text.trim().split("\n").pop()); }
    }
}
