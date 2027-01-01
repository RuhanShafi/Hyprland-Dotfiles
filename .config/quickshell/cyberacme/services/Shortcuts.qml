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

    // Key names as Hyprland knows them, what is printed on them, and their width.
    readonly property var rows: [
        [["escape", "Esc"], ["xf86audiomute", "@volume-muted"], ["xf86audiolowervolume", "@volume", 1, "-"], ["xf86audioraisevolume", "@volume", 1, "+"], ["xf86audiomicmute", "@microphone-off"],
         ["xf86kbdbrightnessdown", "@keyboard", 1, "-"], ["xf86kbdbrightnessup", "@keyboard", 1, "+"], ["xf86monbrightnessdown", "@brightness", 1, "-"], ["xf86monbrightnessup", "@brightness", 1, "+"],
         ["xf86audioprev", "@previous"], ["xf86audioplay", "@play"], ["xf86audionext", "@next"], ["print", "Print", 1.5], ["delete", "Delete", 1.5]],
        [["grave", "`"], ["1", "1"], ["2", "2"], ["3", "3"], ["4", "4"], ["5", "5"], ["6", "6"], ["7", "7"], ["8", "8"], ["9", "9"], ["0", "0"], ["minus", "-"], ["equal", "="], ["backspace", "Back", 2]],
        [["tab", "Tab", 1.5], ["q", "Q"], ["w", "W"], ["e", "E"], ["r", "R"], ["t", "T"], ["y", "Y"], ["u", "U"], ["i", "I"], ["o", "O"], ["p", "P"], ["bracketleft", "["], ["bracketright", "]"], ["backslash", "\\", 1.5]],
        [["caps_lock", "Caps", 1.75], ["a", "A"], ["s", "S"], ["d", "D"], ["f", "F"], ["g", "G"], ["h", "H"], ["j", "J"], ["k", "K"], ["l", "L"], ["semicolon", ";"], ["apostrophe", "'"], ["return", "Enter", 2.25]],
        [["#1", "Shift", 2.25], ["z", "Z"], ["x", "X"], ["c", "C"], ["v", "V"], ["b", "B"], ["n", "N"], ["m", "M"], ["comma", ","], ["period", "."], ["slash", "/"], ["#1", "Shift", 1.75], ["up", "↑"]],
        [["#4", "Ctrl"], ["#64", "Super", 1.25], ["#8", "Alt", 1.25], ["space", "Space", 6.5], ["altgr", "Alt Gr"], ["#4", "Ctrl"], ["left", "←"], ["down", "↓"], ["right", "→"]]
    ]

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
                    const next = JSON.parse(text).filter(b => b.submap === "" && !b.catch_all && !b.release).map(b => {
                        const cut = b.description.indexOf(": ");
                        return { key: b.key.toLowerCase(), mods: b.modmask, name: cut < 0 ? b.description || "No name" : b.description.slice(0, cut), about: cut < 0 ? b.description || "This shortcut has no name" : b.description.slice(cut + 2) };
                    });
                    if (JSON.stringify(next) !== JSON.stringify(root.all)) root.all = next;
                } catch (error) { console.warn("shortcuts: " + error.message); }
            }
        }
    }
}
