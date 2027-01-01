pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.config
import qs.theme

// The power screen: whether it is open, what each choice does, and its pictures.
Singleton {
    id: root
    property bool open: false
    property bool present: false       // stays true while it breaks up
    property string screen: ""
    property string doing: ""          // under way, and the screen stays up
    property string problem: ""
    // `sure` ones close your apps, so they always need a second press.
    readonly property var choices: [
        { name: "lock",    title: "Lock",      key: "L", now: "Lock now",      busy: "Locking",       command: ["sh", "-c", "exec ~/.config/hypr/hyprlock/cyberacme/lock.sh"] },
        { name: "sleep",   title: "Sleep",     key: "S", now: "Sleep now",     busy: "Sleeping",      command: ["systemctl", "suspend"] },
        { name: "logout",  title: "Log out",   key: "O", now: "Log out now",   busy: "Logging out",   sure: true, command: ["loginctl", "terminate-user", Quickshell.env("USER")] },
        { name: "restart", title: "Restart",   key: "R", now: "Restart now",   busy: "Restarting",    sure: true, command: ["systemctl", "reboot"] },
        { name: "off",     title: "Shut down", key: "D", now: "Shut down now", busy: "Shutting down", sure: true, command: ["systemctl", "poweroff"] }
    ]

    function show() {
        const here = Popouts.focused();
        if (open || here === "") return;
        Popouts.close(); Overview.leave(); Shortcuts.close(); Clipboard.close(); Launcher.close(); Settings.close(); gone.stop();
        shownSet = set; screen = here; doing = ""; problem = ""; open = present = true;
    }
    function close() { if (!open) return; open = false; gone.restart(); more.restart(); }
    function toggle() { if (open) close(); else show(); }
    Timer { id: gone; interval: 420 * Math.max(1, Config.motion.speed); onTriggered: root.present = false }

    function run(name) {
        const choice = choices.find(c => c.name === name);
        if (!choice || doing !== "") return;
        problem = "";
        // Lock and sleep wait until the screen is clear.
        if (!choice.sure) { close(); later.command = choice.command; later.restart(); return; }
        doing = name; act(choice.command);
    }
    Timer { id: later; interval: 450; property var command: []; onTriggered: root.act(command) }
    // Test copies of the shell only say what they would do.
    readonly property bool pretend: !!Quickshell.env("CYBERACME_STATE")
    function act(command) {
        if (pretend) { console.log("would run: " + command.join(" ")); return; }
        if (doing === "") { Quickshell.execDetached(command); return; }
        work.command = command; work.running = true;
    }
    Process {
        id: work
        stderr: StdioCollector { id: complaint }
        onExited: code => { if (code !== 0) { root.doing = ""; root.problem = complaint.text.trim().split("\n")[0].slice(0, 90) || "That did not work"; } }
    }

    // What is open, by app name.
    readonly property int windows: ToplevelManager.toplevels.values.length
    readonly property string apps: {
        const names = [];
        for (const t of ToplevelManager.toplevels.values) {
            const name = DesktopEntries.heuristicLookup(t.appId)?.name || t.appId || t.title;
            if (name && !names.includes(name)) names.push(name);
        }
        return names.join(", ");
    }

    // Four pictures at random, a new set every time. The next set is made ready after this one is used.
    readonly property string folder: Config.folder + "/session"
    property int set: 0
    property int shownSet: 0
    readonly property string wall: folder + "/wall.jpg"
    function picture(index) { return "file://" + folder + "/" + shownSet + "/" + index + ".jpg"; }
    function make(which) {
        if (maker.running) return;
        maker.which = which;
        maker.command = ["nice", Quickshell.shellPath("scripts/pictures.sh"), "set", folder + "/" + which, Config.session.pictures.replace(/^~/, Quickshell.env("HOME")), decodeURIComponent(String(Theme.wallpaper).replace("file://", ""))];
        maker.running = true;
    }
    Process { id: maker; property int which: 0; onExited: code => { if (code === 0) root.set = which; } }
    Timer { id: more; interval: 1500; onTriggered: root.make(1 - root.set) }
    // A fresh set for each start of the shell too, once things have settled.
    Timer { interval: 6000; running: true; onTriggered: root.make(1 - root.set) }

    // The wallpaper itself, for shutting down.
    Process { id: walls }
    Timer {
        id: soon; interval: 2500; running: true
        onTriggered: {
            const file = decodeURIComponent(String(Theme.wallpaper).replace("file://", ""));
            if (file === "") return;
            walls.command = ["nice", Quickshell.shellPath("scripts/pictures.sh"), "one", root.wall, file]; walls.running = true;
        }
    }
    Connections { target: Theme; function onWallpaperChanged() { soon.restart(); } }
}
