pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.config
import qs.theme

// Standby: the lock screen's look on a screen you only glance at, with nothing locked. This has what
// modules/lock/Face.qml asks for. It never uses the Lock service, which checks passwords.
Singleton {
    id: root
    property bool open: false
    property bool present: false       // stays true while it breaks up
    property var screens: []           // names

    function pick() {
        const all = Quickshell.screens.map(s => s.name), here = Popouts.focused();
        if (Config.standby.screen === "all") return all;
        const own = Config.standby.screen === "laptop" ? all.filter(n => /^(eDP|LVDS|DSI)/.test(n)) : [];
        return own.length > 0 ? own : all.includes(here) ? [here] : all.slice(0, 1);
    }
    function show() {
        if (open) return;
        const on = pick();
        if (on.length === 0) return;
        gone.stop(); screens = on; change(); if (!gitted.running) gitted.running = true;
        if (on.includes(Popouts.screen)) Popouts.close();
        open = present = true;
    }
    function close() { if (!open) return; open = false; gone.restart(); }
    function toggle() { if (open) close(); else show(); }
    Timer { id: gone; interval: 560 * Math.max(1, Config.motion.speed); onTriggered: root.present = false }
    function lock() { Session.act(Session.choices.find(c => c.name === "lock").command); }

    // It makes way for what you go to on its screen: another workspace, a new window, or one you chose.
    function covers(workspace) { return screens.includes(Hyprland.monitors.values.find(m => m.activeWorkspace?.name === workspace)?.name ?? ""); }
    Connections {
        target: Hyprland; enabled: root.open
        function onRawEvent(event) {
            const parts = event.data.split(",");
            if (event.name === "openwindow" && root.covers(parts[1])) root.close();
            else if (event.name === "workspacev2") moved.restart();
        }
    }
    // Which workspace each of its screens had, to tell a change there from one next to it.
    readonly property string shown: Hyprland.monitors.values.filter(m => screens.includes(m.name)).map(m => m.name + ":" + (m.activeWorkspace?.id ?? "")).join()
    property string before: ""
    onOpenChanged: before = shown
    Timer { id: moved; interval: 60; onTriggered: if (root.shown !== root.before) root.close() }
    onShownChanged: if (open) moved.restart()
    Connections { target: Quickshell; enabled: root.open; function onScreensChanged() { if (!Quickshell.screens.some(s => root.screens.includes(s.name))) { root.open = root.present = false; } } }

    // ---- What the face shows
    readonly property var switches: Switches.list
    function flip(name) { Switches.flip(name); }
    readonly property bool effects: Config.motion.enabled
    readonly property var spots: Sides.spots
    readonly property string notices: Notifications.count > 9 ? "9+" : String(Notifications.count)
    CoverFile { id: album; name: "standby-cover"; wanted: root.present || Settings.open; art: Media.player?.trackArtUrl ?? "" }
    readonly property string cover: album.source
    property var days: []
    Process {
        id: gitted
        command: [Quickshell.shellPath("scripts/lockscreen.py"), "git"]
        stdout: SplitParser { onRead: line => { try { root.days = JSON.parse(line); } catch (error) {} } }
    }
    Timer { interval: 3600000; repeat: true; running: root.open; onTriggered: gitted.running = true }

    // ---- Pictures: the lock screen's folder and slideshow, in an order of its own
    property var picture: null         // { path, accent, music, hour, minute }
    property var next: null
    property int lost: 0
    readonly property string file: Config.folder + "/lock/standby.json"
    readonly property string source: picture ? "file://" + picture.path.split("/").map(encodeURIComponent).join("/") : ""
    property color accent: picture?.accent ? Theme.readable(picture.accent) : Theme.accent
    property color music: picture?.music ? Theme.readable(picture.music) : Theme.music
    Behavior on accent { ColorAnimation { duration: 600 } }
    Behavior on music { ColorAnimation { duration: 600 } }
    function change() {
        if (!next && !picture) { try { next = JSON.parse(ready.text()); } catch (error) {} }
        if (next && next.path !== picture?.path) { picture = next; next = null; }
        if (finder.running) return;
        finder.command = [Quickshell.shellPath("scripts/lockscreen.py"), "picture", Config.lock.pictures, String(Config.lock.maxMb), file, picture?.path ?? ""];
        finder.running = true;
    }
    // For the settings menu, which shows the same.
    function prepare() { if (!picture) change(); if (days.length === 0 && !gitted.running) gitted.running = true; }
    function missing() { if (picture && lost < 5) { lost++; picture = null; change(); } }
    Process {
        id: finder
        stdout: StdioCollector { onStreamFinished: { try { root.next = JSON.parse(text); } catch (error) { return; } if (!root.picture) root.change(); } }
    }
    FileView { id: ready; path: root.file; blockLoading: true; printErrors: false }
    Timer { interval: Math.max(5, Config.lock.minutes * 60) * 1000; repeat: true; running: Config.lock.slideshow && root.open; onTriggered: root.change() }
}
