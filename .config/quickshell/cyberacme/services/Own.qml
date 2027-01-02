pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Widgets you make: what a command prints goes on the bar. The first line shows there, and the second while you point at it.
// A command only runs while its widget is on a bar, or when you test it. It is stopped after a minute.
Singleton {
    id: root
    readonly property var names: Object.keys(Config.own.widgets).filter(n => Registry.kind(n) === "own")
    // What each said last: { text, more, at, took, code, running, past }.
    property var said: ({})
    function of(name) { return said[name] ?? ({ text: "", more: "", at: 0, took: 0, code: 0, running: false, past: [] }); }
    function note(name, what) { said = Object.assign({}, said, { [name]: Object.assign({}, of(name), what) }); }
    function number(name) { const m = of(name).text.replace(",", ".").match(/-?\d+(\.\d+)?/); return m ? Number(m[0]) : NaN; }
    function share(name) { const full = Number(Widgets.get(name, "full")) || 100; return Math.max(0, Math.min(1, (number(name) || 0) / full)); }
    // Printed nothing, or what you said hides it.
    function hidden(name) { const s = of(name); return s.at > 0 && s.code === 0 && (s.text === "" || s.text === Widgets.get(name, "hide")); }
    function failed(name) { const s = of(name); return s.at > 0 && s.code !== 0; }
    function shown(name) { const s = of(name); return s.at === 0 ? "..." : s.text !== "" ? s.text : s.code !== 0 ? "Error" : "-"; }
    function warns(name) { const above = Widgets.get(name, "above"); return above !== "" && !isNaN(Number(above)) && number(name) > Number(above); }

    property var runners: ({})
    function run(name) { runners[name]?.go(); }

    // ---- Making and deleting
    function make() {
        const all = Config.own.widgets; let i = 1; while (("own:" + i) in all) i++;
        return Config.set("own.widgets", Object.assign({}, all, { ["own:" + i]: { name: "New widget" } }), "") ? "own:" + i : "";
    }
    // Off every bar and out of every group too, all undone together.
    function remove(name) {
        const all = Object.assign({}, Config.own.widgets), without = list => list.filter(n => n !== name); delete all[name];
        const extras = JSON.parse(JSON.stringify(Config.bar.extras)), screens = JSON.parse(JSON.stringify(Config.bar.screens));
        for (const g in extras) if (Array.isArray(extras[g].items)) extras[g].items = without(extras[g].items);
        for (const s in screens) for (const b of ["top", "rail"]) if (Array.isArray(screens[s][b])) screens[s][b] = without(screens[s][b]);
        return Config.setAll([["own.widgets", all], ["bar.top", without(Config.bar.top)], ["bar.rail", without(Config.bar.rail)], ["bar.extras", extras], ["bar.screens", screens]]);
    }

    // Nothing waits for these, and they wait for the shell to be up.
    property bool ready: false
    Timer { interval: 2500; running: true; onTriggered: root.ready = true }
    Variants {
        model: root.names
        Scope {
            id: runner
            required property string modelData
            readonly property string command: (Widgets.get(modelData, "command") ?? "").trim()
            readonly property int every: Widgets.get(modelData, "every") ?? 600
            readonly property bool held: Widgets.unplugged && Widgets.get(modelData, "hold") === true
            readonly property bool active: root.ready && command !== "" && !held && Bars.everywhere.includes(modelData)
            property double began: 0
            function go() { if (command === "") return; if (process.running) return; began = Date.now(); root.note(modelData, { running: true }); process.command = ["timeout", "-k", "2", "60", "sh", "-c", command]; process.running = true; }
            Component.onCompleted: root.runners[modelData] = runner
            Component.onDestruction: if (root.runners[modelData] === runner) delete root.runners[modelData]
            // A new command, once you have finished typing it.
            onCommandChanged: if (root.ready) { root.note(modelData, { past: [] }); if (active) soon.restart(); }
            onActiveChanged: if (active && Date.now() - root.of(modelData).at > every * 1000) soon.restart()
            Timer { id: soon; interval: 200; onTriggered: if (runner.active) runner.go() }
            Timer { interval: Math.max(5, runner.every) * 1000; repeat: true; running: runner.active && runner.every > 0; onTriggered: runner.go() }
            Process {
                id: process
                stdout: StdioCollector { id: out }
                stderr: StdioCollector { id: wrong }
                onExited: code => {
                    const lines = out.text.split("\n").map(l => l.replace(/\x1b\[[0-9;]*m/g, "").trim()), text = (lines[0] ?? "").slice(0, 80);
                    const m = text.replace(",", ".").match(/-?\d+(\.\d+)?/), past = m ? [...root.of(runner.modelData).past, Number(m[0])].slice(-12) : root.of(runner.modelData).past;
                    root.note(runner.modelData, { text: text, more: (lines[1] ?? "").slice(0, 120), at: Date.now(), took: Date.now() - runner.began, code: code, running: false, past: past, wrong: wrong.text.trim().split("\n").pop().slice(0, 160) });
                }
            }
        }
    }
}
