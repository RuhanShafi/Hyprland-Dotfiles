pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.config

// The shortcuts page: whether it is open, and every shortcut Hyprland really has.
// Names come from each shortcut's description in the Hyprland config, "Short: What it does".
Singleton {
    id: root
    property bool open: false
    property bool present: false       // stays true while it breaks up
    property string screen: ""
    property var all: []               // { key, mods, name, about }

    function show() {
        const here = Popouts.focused();
        if (open || here === "" || Session.open) return;
        Popouts.close(); Overview.leave(); Clipboard.close(); Launcher.close(); Settings.close(); gone.stop();
        read(); screen = here; open = present = true;
    }
    function close() { if (!open) return; open = false; gone.restart(); }
    function toggle() { if (open) close(); else show(); }
    Timer { id: gone; interval: 420 * Math.max(1, Config.motion.speed); onTriggered: root.present = false }

    // Shortcuts still work while it is up. If one opened something, get out of the way.
    Connections {
        target: Hyprland
        enabled: root.open
        function onRawEvent(event) { if (["openwindow", "workspacev2", "activespecial"].includes(event.name)) root.close(); }
    }

    readonly property var held: [["Super", 64], ["Ctrl", 4], ["Alt", 8], ["Shift", 1]]
    function modName(mods) { return held.filter(h => mods & h[1]).map(h => h[0]).join(" "); }

    function read() { ask.running = true; }
    Component.onCompleted: read()
    Process {
        id: ask
        command: ["hyprctl", "binds", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const next = JSON.parse(text).filter(b => b.submap === "" && !b.catch_all).map(b => {
                        const cut = b.description.indexOf(": ");
                        return { key: b.key.toLowerCase(), mods: b.modmask, name: cut < 0 ? b.description || "No name" : b.description.slice(0, cut), about: cut < 0 ? b.description || "This shortcut has no name" : b.description.slice(cut + 2) };
                    });
                    if (JSON.stringify(next) !== JSON.stringify(root.all)) root.all = next;
                } catch (error) { console.warn("shortcuts: " + error.message); }
            }
        }
    }
}
