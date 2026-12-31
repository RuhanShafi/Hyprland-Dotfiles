pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

// Everything the system popout shows. Reads only while `wanted`.
Singleton {
    id: root
    property bool wanted: false
    property var data: null
    property string problem: ""
    onWantedChanged: if (!wanted) { closing = ({}); }

    Process {
        running: root.wanted
        command: ["python3", Quickshell.shellPath("scripts/system.py")]
        stdout: SplitParser { onRead: line => { try { root.data = JSON.parse(line); root.problem = ""; } catch (error) {} } }
        onExited: code => { if (root.wanted) root.problem = "Could not read the system"; }
    }

    function gb(bytes) { return (bytes / 1073741824).toFixed(1); }
    function entry(name) { return DesktopEntries.heuristicLookup(name); }
    function title(name) {
        const known = entry(name)?.name.replace(/\s*\(.*\)/, "") || name.replace(/[-_.]+/g, " ");
        return known.charAt(0).toUpperCase() + known.slice(1);
    }
    // Only apps with a window can be closed, so nothing the desktop needs is ever stopped.
    function windows(app) { return Hyprland.toplevels.values.filter(t => app.pids.includes(t.lastIpcObject?.pid)); }

    // name → when it was asked to close
    property var closing: ({})
    property double now: 0
    Timer { interval: 1000; repeat: true; running: root.wanted && Object.keys(root.closing).length > 0; onTriggered: root.now = Date.now() }
    function stuck(app) { return closing[app.name] !== undefined && now - closing[app.name] > 5000 && windows(app).length > 0; }
    function close(app) {
        const list = windows(app);
        if (stuck(app)) return Quickshell.execDetached(["kill", "-KILL", ...new Set(list.map(t => String(t.lastIpcObject.pid)))]);
        list.forEach(t => t.wayland?.close());
        now = Date.now();
        closing = Object.assign({}, closing, { [app.name]: now });
    }
}
