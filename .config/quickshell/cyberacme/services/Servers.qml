pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.config

// Local servers and Docker containers. scripts/servers.py finds them and carries out what you press; this keeps what it says.
Singleton {
    id: root
    property var local: []             // { id, name, kind, port, who, address, url, web, folder, command, since, cpu, mem, log }
    property var groups: []            // { id, name, parts: [{ id, name, title, state, ports, ... }] }
    property var unused: []
    property var units: []
    property bool docker: false
    property bool ready: false
    property bool wanted: false        // the submenu is open

    readonly property var parts: [].concat(...groups.map(g => g.parts))
    readonly property var running: parts.filter(p => p.runs)
    readonly property bool counts: Config.servers.count && Config.servers.services
    readonly property int count: local.length + running.length + (counts ? units.filter(u => u.on).length : 0)
    readonly property var broken: parts.filter(p => p.state === "broken")
    // Once you have looked, the bar calms down. The list still says so.
    property var seen: ({})
    readonly property bool alarm: broken.some(p => !seen[p.id])
    readonly property bool starting: parts.some(p => p.state === "starting") || parts.some(p => busy[p.id] === "start")
    onBrokenChanged: { const next = {}; for (const p of broken) if (seen[p.id] || wanted) next[p.id] = true; seen = next; }
    onWantedChanged: {
        tell({ open: wanted });
        if (wanted) { const next = {}; for (const p of broken) next[p.id] = true; seen = next; } else { logOf = ""; history = {}; failed = {}; }
    }

    property double now: Date.now()
    Timer { interval: 5000; repeat: true; triggeredOnStart: true; running: root.wanted; onTriggered: root.now = Date.now() }
    function length(since) { const m = Math.max(0, Math.floor((now - since) / 60000)); return m < 1 ? "under a minute" : m < 60 ? m + " min" : m < 1440 ? Math.floor(m / 60) + " h" : Math.floor(m / 1440) + (m < 2880 ? " day" : " days"); }
    function ago(at) { const d = Math.floor((now - at) / 86400000); return at === 0 ? "" : now - at < 60000 ? "just now" : d < 14 ? length(at) + " ago" : d < 60 ? Math.floor(d / 7) + " weeks ago" : Math.floor(d / 30) + " months ago"; }
    function size(bytes) { const mb = bytes / 1048576; return mb < 1000 ? Math.round(mb) + " MB" : (mb / 1024).toFixed(1) + " GB"; }
    function state(p) {
        return busy[p.id] ? ({ start: "Starting", stop: "Stopping", kill: "Stopping", restart: "Restarting" })[busy[p.id]] : p.loops ? "Keeps crashing" : p.unwell ? "Running, but its own check fails" : p.state === "broken" ? "Crashed " + ago(p.ended)
            : p.state === "starting" ? "Starting" : p.state === "paused" ? "Paused" : p.state === "on" ? "Running for " + length(p.since) : p.since === 0 ? "Never started" : "Stopped " + ago(p.ended);
    }

    // ---- How busy, and the last readings of each
    property var load: ({})            // { id: { cpu, mem } }
    property var history: ({})         // { id: [0 to 1] }, scaled to its own highest
    function note(all) {
        const next = {};
        for (const id in all) next[id] = all[id].cpu === null || all[id].cpu === undefined ? history[id] ?? [] : (history[id] ?? []).concat(all[id].cpu).slice(-60);
        history = Object.assign({}, history, next); load = Object.assign({}, load, all);
    }
    function bars(id) { const list = history[id] ?? [], top = Math.max(0.05, ...list); return list.map(v => v / top); }

    // ---- One log
    property string logOf: ""
    property var log: []               // [clock, text, looks bad]
    readonly property ListModel lines: ListModel {}   // the same, for showing
    function follow(id) { if (id === logOf) return; logOf = id; write(true, []); tell({ log: id || null }); }

    function write(fresh, more) {
        log = (fresh ? [] : log).concat(more).slice(-400);
        if (fresh) lines.clear();
        for (const l of more) lines.append({ clock: l[0], said: l[1], bad: l[2] });
        if (lines.count > 400) lines.remove(0, lines.count - 400);
    }

    // ---- What you press
    property var busy: ({})            // { id: what }
    property var failed: ({})          // { id: why }
    function act(what, id) {
        const next = Object.assign({}, busy); next[id] = what; busy = next;
        const fine = Object.assign({}, failed); delete fine[id]; failed = fine;
        tell({ do: what, id: id });
    }
    property string lastUrl: ""
    function visit(url) { lastUrl = url; Quickshell.execDetached(["xdg-open", url]); Popouts.close(); }
    // The one you opened last, if it still runs, or else the newest.
    function visitLast() { const urls = local.filter(l => l.web).map(l => l.url).concat(...running.map(p => p.ports.filter(o => o.web).map(o => link(o)))), url = urls.includes(lastUrl) ? lastUrl : urls[0]; if (url) visit(url); return url !== undefined; }
    function link(port) { return "http://localhost:" + port.port; }
    function copy(text) { Quickshell.execDetached(["wl-copy", "--", text]); }
    function terminal(command) { Quickshell.execDetached(["kitty"].concat(command)); Popouts.close(); }
    function shell(p) { terminal(["docker", "exec", "-it", p.name, "sh", "-c", "command -v bash >/dev/null && exec bash; exec sh"]); }
    function fullLog(p) { terminal(["--hold", "docker", "logs", "--follow", "--tail", "1000", p.name]); }
    // System services need your password, and sudo asks for it in the terminal.
    function unit(u) { terminal(["sudo", "systemctl", u.on ? "stop" : "start", u.name]); }
    // The window a server was started in.
    function windowOf(one) { return Hyprland.toplevels.values.find(w => one.chain.includes(w.lastIpcObject?.pid ?? -1)) ?? null; }
    function goTo(one) { const w = windowOf(one); if (w) { Popouts.close(); Launcher.go(w); } }

    // ---- The script
    function tell(what) { if (script.running) script.write(JSON.stringify(what) + "\n"); }
    readonly property var setup: ({ local: Config.servers.local, docker: Config.servers.docker, count: counts, units: Config.servers.services ? words(Config.servers.units) : [], ignore: words(Config.servers.ignore).map(Number).filter(n => n > 0) })
    readonly property string setupText: JSON.stringify(setup)
    onSetupTextChanged: tell({ set: setup })
    function words(text) { return String(text).split(/[\s,]+/).filter(w => /^[\w@.:-]+$/.test(w) && !w.startsWith("-")); }
    function hear(line) {
        let said; try { said = JSON.parse(line); } catch (error) { return; }
        if (said.local) { local = said.local; const all = {}; for (const l of said.local) if (l.mem !== undefined) all[l.id] = { cpu: l.cpu, mem: l.mem }; if (wanted) note(all); }
        else if (said.docker) { docker = said.docker.there; groups = said.docker.groups; unused = said.docker.unused; ready = true; }
        else if (said.services) units = said.services;
        else if (said.busy) { if (wanted) note(said.busy); }
        else if (said.log) { if (said.log.id === logOf) write(said.log.fresh, said.log.lines); }
        else if (said.done) { const next = Object.assign({}, busy); delete next[said.done.id]; busy = next; if (said.done.text) { const bad = Object.assign({}, failed); bad[said.done.id] = said.done.text; failed = bad; } }
        else if (said.crashed && Config.servers.alert) {
            const c = said.crashed;
            Quickshell.execDetached(["notify-send", "-a", "Servers", "-u", "normal", c.name + " crashed", (c.project ? "Part of " + c.project + ". " : "") + "It ended with code " + c.code + ". Its log is in the Servers menu."]);
        }
    }
    Process {
        id: script
        running: true; stdinEnabled: true
        command: [Quickshell.shellPath("scripts/servers.py")]
        stdout: SplitParser { onRead: line => root.hear(line) }
        onStarted: { root.tell({ set: root.setup }); if (root.wanted) root.tell({ open: true }); if (root.logOf) root.tell({ log: root.logOf }); }
        onExited: { root.local = []; root.groups = []; root.unused = []; root.docker = false; root.busy = {}; again.start(); }
    }
    Timer { id: again; interval: 10000; onTriggered: script.running = true }
}
