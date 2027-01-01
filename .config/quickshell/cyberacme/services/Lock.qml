pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pam
import qs.config
import qs.theme

// The lock screen: its password, its pictures and how far along it is. Only lock.qml uses this,
// which runs on its own so that nothing that happens to the bars can affect it.
Singleton {
    id: root
    readonly property bool effects: Config.motion.enabled

    // ---- Coming and going
    property string phase: "waiting"   // waiting, falling, here, rising
    property var stills: ({})          // what each screen showed, by name. Kept in memory only.
    readonly property bool quick: Quickshell.env("CYBERACME_LOCK_QUICK") === "1" // about to sleep
    readonly property int away: effects ? 1300 * Config.lock.pace : 0       // how long the desktop takes to fall
    readonly property int back: !effects ? 220 : (Config.lock.rise ? 640 : 320) * Config.lock.pace      // and to come back
    signal unlocked()
    // Starts once every screen is really covered.
    function begin() { if (phase !== "waiting") return; phase = effects && !quick ? "falling" : "here"; settled.start(); }
    Timer { id: settled; interval: root.away + 900 * Config.lock.pace; onTriggered: if (root.phase === "falling") root.phase = "here" }
    Timer { id: open; interval: root.back + 40; onTriggered: root.unlocked() }

    // ---- Password
    property string typed: ""
    property string state: ""          // "", checking, wrong, open
    property string problem: ""
    property string said: ""
    property int tries: 0
    signal kicked()                    // a key was pressed
    signal refused()

    function type(text) { if (state === "open") return; if (state === "wrong") state = ""; if (text !== typed) { typed = text; kicked(); } }
    function submit() {
        if (typed === "" || state === "checking" || state === "open") return;
        state = "checking"; said = "";
        if (!pam.start()) wrong("Could not check it");
    }
    function wrong(why) { typed = ""; problem = why; state = "wrong"; tries++; refused(); calm.restart(); }
    Timer { id: calm; interval: 4000; onTriggered: if (root.state === "wrong") root.state = "" }
    PamContext {
        id: pam
        config: "login"
        onPamMessage: {
            if (responseRequired) respond(root.typed);
            else if (message) root.said += message + " ";
        }
        onCompleted: result => {
            if (result === PamResult.Success) {
                root.typed = ""; root.state = "open"; root.phase = "rising"; open.start();
                return;
            }
            const wait = root.said.match(/(\d+) minutes? left/);
            root.wrong(wait ? "Locked for " + wait[1] + " min" : /locked/.test(root.said) ? "Too many tries" : result === PamResult.Error ? "Could not check it" : "Wrong password");
        }
    }

    // ---- Pictures
    readonly property string file: Config.folder + "/lock/next.json"
    property var picture: null         // { path, accent, music, hour, minute }
    property var next: null
    readonly property string source: picture ? "file://" + picture.path.split("/").map(encodeURIComponent).join("/") : ""
    property color accent: picture?.accent ? Theme.readable(picture.accent) : Theme.accent
    property color music: picture?.music ? Theme.readable(picture.music) : Theme.music
    Behavior on accent { ColorAnimation { duration: 600 } }
    Behavior on music { ColorAnimation { duration: 600 } }

    function change() {
        if (next && next.path !== picture?.path) { picture = next; next = null; }
        find();
    }
    function find() {
        if (finder.running) return;
        finder.command = [Quickshell.shellPath("scripts/lockscreen.py"), "picture", Config.lock.pictures, String(Config.lock.maxMb), file, picture?.path ?? ""];
        finder.running = true;
    }
    function missing() { if (picture && lost < 5) { lost++; picture = null; change(); } }
    property int lost: 0
    Process {
        id: finder
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.next = JSON.parse(text); } catch (error) { return; }
                if (!root.picture) root.change();
            }
        }
    }
    FileView { id: ready; path: root.file; blockLoading: true; printErrors: false }
    Timer {
        interval: Math.max(5, Config.lock.minutes * 60) * 1000
        repeat: true; running: Config.lock.slideshow && root.phase !== "rising"
        onTriggered: root.change()
    }

    // ---- Small things
    property var days: []
    Process {
        running: true
        command: [Quickshell.shellPath("scripts/lockscreen.py"), "git"]
        stdout: SplitParser { onRead: line => { try { root.days = JSON.parse(line); } catch (error) {} } }
    }
    // The shell counts notifications. swaync does when Waybar is used instead.
    property string notices: "0"
    Process {
        id: counter
        command: ["sh", "-c", "qs -c cyberacme ipc call notifications count 2>/dev/null || { pgrep -x swaync >/dev/null && swaync-client -c -sw; }"]
        stdout: StdioCollector { onStreamFinished: { const n = parseInt(text); root.notices = isNaN(n) ? "0" : n > 9 ? "9+" : String(n); } }
    }
    Timer { interval: 10000; running: true; repeat: true; triggeredOnStart: true; onTriggered: counter.running = true }
    // The quick switches belong to the shell, so it is asked about them while they are shown.
    property var switches: []
    readonly property bool flips: !Pieces.options("lock", "switches").hide
    function flip(name) { flipper.command = ["qs", "-c", "cyberacme", "ipc", "call", "switches", "flip", name]; flipper.running = true; }
    Process { id: flipper; onExited: { switcher.running = true; later.restart(); } }
    Process {
        id: switcher
        command: ["qs", "-c", "cyberacme", "ipc", "call", "switches", "state"]
        stdout: StdioCollector { onStreamFinished: { try { root.switches = JSON.parse(text); } catch (error) { root.switches = []; } } }
    }
    Timer { id: later; interval: 700; onTriggered: switcher.running = true }
    Timer { interval: 10000; running: root.flips; repeat: true; triggeredOnStart: true; onTriggered: switcher.running = true }
    // Where the bar has its menu and bell on each screen, so that they stay put. Empty without the shell.
    property var spots: ({})
    Connections { target: Quickshell; function onScreensChanged() { again.restart(); } }
    Timer { id: again; interval: 1500; onTriggered: asked.running = true } // the bars have moved by then
    Process {
        id: asked
        running: true
        command: ["qs", "-c", "cyberacme", "ipc", "call", "bars", "spots"]
        stdout: StdioCollector { onStreamFinished: { try { root.spots = JSON.parse(text); } catch (error) {} } }
    }
    CoverFile { id: cover; name: "lock-cover"; wanted: true; art: Media.player?.trackArtUrl ?? "" }
    readonly property string cover: cover.source

    Component.onCompleted: {
        try { picture = JSON.parse(ready.text()); } catch (error) {}
        find();
    }
}
