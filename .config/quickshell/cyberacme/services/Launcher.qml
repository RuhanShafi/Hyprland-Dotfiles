pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.config
import qs.theme

// The launcher: whether it is open, its categories, what is in each, and what each thing can do.
// Typing searches every category at once; Apps then also shows the best of the others.
Singleton {
    id: root
    property bool open: false
    property bool present: false       // stays true while it breaks up
    property string screen: ""
    property string find: ""
    property int group: 3
    property var at: ({})              // which one is chosen in each category
    property int act: 0                // which of its actions
    readonly property var groups: [
        { name: "Commands", symbol: "app-terminal" }, { name: "Files", symbol: "app-files" }, { name: "Windows", symbol: "app-window" },
        { name: "Apps", symbol: "logo" }, { name: "Web", symbol: "app-web" }, { name: "Code", symbol: "app-code" },
        { name: "Media", symbol: "app-music" }, { name: "Games", symbol: "app-game" }, { name: "System", symbol: "app-settings" }
    ]
    // Which symbols belong to the smaller groups of apps.
    readonly property var kinds: ({ Web: ["web", "chat", "remote"], Code: ["code", "terminal"], Media: ["music", "video", "picture"], Games: ["game"], System: ["settings", "files"] })

    function show() {
        const here = Popouts.focused();
        if (open || here === "" || Session.open) return;
        Popouts.close(); Overview.leave(); Shortcuts.close(); Clipboard.close(); Settings.close(); gone.stop();
        Hyprland.refreshToplevels(); readFolder(home); programs.running = true;
        deal(); now = new Date(); find = ""; hits = []; at = {}; act = 0; if (Config.launcher.start !== "Last") group = Math.max(0, groups.findIndex(g => g.name === Config.launcher.start)); screen = here; open = present = true;
    }
    function close() { if (!open) return; open = false; gone.restart(); more.restart(); }
    function toggle() { if (open) close(); else show(); }
    Timer { id: gone; interval: 460 * Math.max(1, Config.motion.speed); onTriggered: root.present = false }
    Connections {
        target: Hyprland
        enabled: root.open
        function onRawEvent(event) { if (["workspacev2", "activespecial"].includes(event.name)) root.close(); }
    }

    // Moving about
    readonly property var list: listOf(group)
    readonly property int chosen: Math.max(0, Math.min(list.length - 1, at[group] ?? (group === 1 && text === "" && folder !== "/" ? 1 : 0)))
    readonly property var item: list[chosen] ?? null
    readonly property var acts: item ? actions(item) : []
    function put(index) { const next = Object.assign({}, at); next[group] = Math.max(0, Math.min(list.length - 1, index)); at = next; act = 0; }
    function choose(index) { if (index !== chosen) put(index); }
    function turn(by) { const next = Math.max(0, Math.min(groups.length - 1, group + by)); if (next !== group) { group = next; act = 0; } }
    function search(text) { find = text.replace(/^\s+/, ""); at = {}; act = 0; if (find === "") hits = []; look.restart(); }
    function nextAct(by) { const n = acts.length; if (n > 0) act = (act + by + n) % n; }
    function run(which) {
        const thing = item, action = acts[which];
        if (!thing || !action) return;
        if (!action.stay) close();
        action.run();
        if (action.stay) act = 0;
        if (thing.kind === "app" && !action.quiet) used(thing.id);
    }

    function start(command, folder) { Quickshell.execDetached({ command: command, workingDirectory: folder || home }); }
    readonly property string home: Quickshell.env("HOME")
    readonly property string shell: Quickshell.env("SHELL") || "sh"
    property var now: new Date()

    // What each category holds. While typing, only what matches.
    readonly property string text: find.toLowerCase().trim()
    readonly property var words: text.split(/\s+/)
    function listOf(index) {
        const name = groups[index].name;
        if (name === "Commands") return commands;
        if (name === "Files") return files;
        if (name === "Windows") return windows;
        if (name !== "Apps") return apps.filter(a => kinds[name].includes(a.look2));
        if (text === "") return apps;
        return sum.concat(planning, apps.slice(0, 7), pages, dates, windows.slice(0, 3), files.slice(0, 4), apps.length + windows.length + files.length === 0 ? commands.slice(0, 3) : [], !Config.launcher.web ? [] : [{ key: "web", kind: "web", name: "Search for " + find.trim(), note: "Web", symbol: "search", look: "" }]);
    }
    // Events by name, and "add lunch tomorrow 1pm" makes one.
    readonly property var dates: text.length < 2 || !Agenda.present ? [] : Agenda.upcoming.filter(e => words.every(w => (e.title + " " + e.place).toLowerCase().includes(w))).slice(0, 3)
        .map(e => ({ key: "event:" + e.key, kind: "event", event: e, name: e.title, note: Agenda.short(e.first), more: Agenda.when(e) + (e.place ? ", " + e.place : ""), look: "", symbol: "calendar" }))
    readonly property var planning: { const m = find.match(/^add\s+(\S.*)$/i); return !m || !Agenda.present || !Agenda.place ? [] : [{ key: "add", kind: "add", name: m[1].trim(), note: "New event", more: "Goes to " + Agenda.place.name + ". Say when in plain words, such as fri 3pm", look: "", symbol: "calendar" }]; }
    // The settings menu and its pages, by name.
    readonly property var pages: text.length < 2 ? [] : [{ page: -1, name: "Settings", words: "settings shell preferences" }].concat([{ page: -2, name: "Servers", words: "servers docker containers ports localhost services" }], Settings.pages.map((p, i) => ({ page: i, name: p.name + " settings", words: (p.name + " settings " + p.about).toLowerCase() })))
        .filter(p => words.every(w => p.words.includes(w))).slice(0, 2).map(p => ({ key: "settings:" + p.page, kind: "settings", name: p.name, note: "Shell", more: p.page === -2 ? "What runs on this computer and in Docker" : "Change how the shell looks and works", look: "", symbol: p.page === -2 ? "server" : "settings", page: p.page }))
    readonly property var totals: text === "" ? [] : groups.map((g, i) => g.name === "Apps" ? apps.length : listOf(i).length)

    // Apps, most used first, one of each name.
    readonly property var everyApp: {
        if (!present && !Settings.present) return []; // the settings show it too
        const seen = new Set();
        return DesktopEntries.applications.values.filter(e => !e.noDisplay && e.name && e.command.length > 0)
            .sort((a, b) => (Config.launcher.often ? (counts[b.id] ?? 0) - (counts[a.id] ?? 0) : 0) || a.name.localeCompare(b.name))
            .filter(e => !seen.has(e.name) && seen.add(e.name))
            .map(e => ({ key: "app:" + e.id, kind: "app", id: e.id, entry: e, name: Apps.brief(e.name).replace(/ \(Launcher\)$/, ""), look: e.id, look2: Apps.symbol(e.id).replace("app-", ""), symbol: "",
                words: [e.name, Apps.brief(e.name), e.genericName, e.id].concat(e.keywords).join(" ").toLowerCase() }));
    }
    readonly property var apps: text === "" ? everyApp : everyApp.map(a => [fit(a), a]).filter(a => a[0] > 0).sort((a, b) => b[0] - a[0]).map(a => a[1])
    // How well an app fits what was typed, 0 for not at all.
    function fit(thing) {
        const name = thing.name.toLowerCase(), habit = Math.min(15, Math.log(1 + (counts[thing.id] ?? 0)) * 4);
        const base = name === text ? 120 : name.startsWith(text) ? 100 : name.split(/[\s-]+/).some(w => w.startsWith(text)) ? 80
            : name.includes(text) ? 60 : words.every(w => thing.words.includes(w)) ? 30 : 0;
        if (base > 0) return base + habit;
        // The letters in order, such as "vsc".
        let next = 0;
        for (const letter of name) if (letter === text[next]) next++;
        return text.length > 1 && next === text.length && name[0] === text[0] ? 10 + habit / 2 : 0;
    }

    // Open windows, the latest used first.
    function place(window) { const id = window.workspace?.id ?? 0; return id > 0 ? String((id - 1) % Workspaces.perMonitor + 1) : "scratchpad"; }
    readonly property var around: present ? Hyprland.toplevels.values.filter(w => w.workspace && Overview.app(w) !== "") : []
    readonly property var openBy: { const all = {}; for (const w of around) { const name = Apps.title(Overview.app(w)); (all[name] = all[name] ?? []).push(w); } return all; }
    readonly property var windows: around.map(w => ({ key: "window:" + w.address, kind: "window", window: w, name: w.title || Apps.title(Overview.app(w)), note: "On " + place(w), look: Overview.app(w), symbol: "", urgent: w.urgent }))
        .filter(w => words.every(word => (w.name + " " + Apps.title(w.look) + " " + Apps.brief(Apps.title(w.look))).toLowerCase().includes(word)))
        .sort((a, b) => (a.window.lastIpcObject?.focusHistoryID ?? 99) - (b.window.lastIpcObject?.focusHistoryID ?? 99))
    function go(window) {
        const id = window.workspace?.id ?? 0;
        if (id > 0 && !window.workspace.active) Switching.jump(id);
        Hyprland.dispatch(`hl.dsp.focus({ window = 'address:0x${window.address}' })`);
    }
    function bring(window) {
        const here = Hyprland.monitors.values.find(m => m.name === screen)?.activeWorkspace?.id ?? 0;
        if (here > 0) Hyprland.dispatch(`hl.dsp.window.move({ workspace = '${here}', follow = false, window = 'address:0x${window.address}' })`);
        Hyprland.dispatch(`hl.dsp.focus({ window = 'address:0x${window.address}' })`);
    }

    // Files: a folder at a time, or, while typing, from everywhere in your home folder.
    property string folder: ""
    property var inside: []
    property var hits: []
    readonly property var looks: [[/\.(jpe?g|png|webp|gif|bmp|avif|svg)$/i, "app-picture"], [/\.(mp3|flac|ogg|wav|m4a|opus)$/i, "app-music"], [/\.(mp4|mkv|webm|mov|avi)$/i, "app-video"],
        [/\.(qml|js|ts|lua|py|sh|c|cpp|h|rs|json|toml|ya?ml|html|css|java|cs|zsh)$/i, "app-code"]]
    function base(path) { return path.split("/").pop(); }
    function parent(path) { return path.replace(/\/[^\/]*$/, "") || "/"; }
    function short(path) { return path === home ? "~" : path.startsWith(home + "/") ? "~" + path.slice(home.length) : path; }
    function size(bytes) { return bytes >= 1073741824 ? (bytes / 1073741824).toFixed(1) + " GB" : bytes >= 1048576 ? (bytes / 1048576).toFixed(1) + " MB" : Math.max(1, Math.round(bytes / 1024)) + " KB"; }
    function file(path, isFolder, note, more) { return { key: "file:" + path, kind: isFolder ? "folder" : "file", path: path, name: base(path), note: note, more: more, look: "", symbol: isFolder ? "app-files" : (looks.find(l => l[0].test(path)) ?? [0, "app-document"])[1] }; }
    readonly property var files: {
        if (text === "") return (folder !== "/" && folder !== "" ? [{ key: "up", kind: "up", name: "Back to " + (parent(folder) === home ? "Home" : parent(folder).startsWith(home) ? base(parent(folder)) : parent(folder)), note: "", look: "", symbol: "chevron-left" }] : []).concat(inside);
        const here = inside.filter(f => words.every(w => f.name.toLowerCase().includes(w))), have = new Set(here.map(f => f.path));
        return here.concat(hits.filter(f => !have.has(f.path) && f.name.toLowerCase().includes(text))).slice(0, 60);
    }
    // One look at a time, so that an answer always belongs to its question.
    function readFolder(path) { folder = path; inside = []; reread(); }
    function reread() { if (reader.running) { reader.running = false; return; } reader.asked = folder; reader.running = true; }
    function seek() { if (text.length < 2) hits = []; else if (finder.running) finder.running = false; else { finder.asked = text; finder.running = true; } }
    function enter(path) { readFolder(path); find = ""; const next = Object.assign({}, at); next[1] = 1; at = next; act = 0; }
    function up() { if (folder === "/" || folder === "") return; const from = folder; coming = from; enter(parent(folder)); }
    property string coming: ""         // the folder just left, to choose it in the one above
    Process {
        id: reader
        onExited: if (asked !== root.folder) root.reread()
        property string asked: ""
        command: ["timeout", "3", "find", asked, "-mindepth", "1", "-maxdepth", "1", "-not", "-name", ".*", "-printf", "%Y\\t%s\\t%T@\\t%f\\n"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (reader.asked !== root.folder) return;
                const stem = root.folder === "/" ? "/" : root.folder + "/";
                root.inside = text.split("\n").filter(l => l).map(l => l.split("\t")).filter(p => p.length === 4).map(p => {
                    const when = Qt.formatDate(new Date(Number(p[2]) * 1000), "d MMMM yyyy");
                    return p[0] === "d" ? root.file(stem + p[3], true, "", "Folder, " + when) : root.file(stem + p[3], false, root.size(Number(p[1])), root.size(Number(p[1])) + ", " + when);
                }).sort((a, b) => (a.kind === "folder" ? 0 : 1) - (b.kind === "folder" ? 0 : 1) || a.name.localeCompare(b.name));
                if (root.coming !== "") { const back = root.files.findIndex(f => f.path === root.coming); root.coming = ""; if (back > 0) { const next = Object.assign({}, root.at); next[1] = back; root.at = next; } }
            }
        }
    }
    Timer { id: look; interval: 130; onTriggered: root.seek() }
    Process {
        id: finder
        onExited: if (asked !== root.text && !look.running) root.seek()
        property string asked: ""
        command: ["timeout", "2", "fd", "--ignore-case", "--fixed-strings", "--type", "f", "--type", "d", "--max-results", "400", "--", asked, root.home]
        stdout: StdioCollector {
            onStreamFinished: {
                if (finder.asked !== root.text) return;
                const rank = p => (root.base(p).toLowerCase().startsWith(finder.asked) ? 0 : 100) + p.split("/").length * 4 + root.base(p).length / 10;
                root.hits = text.split("\n").filter(p => p).map(p => [p.replace(/\/$/, ""), p.endsWith("/")]).sort((a, b) => rank(a[0]) - rank(b[0])).slice(0, 40)
                    .map(p => root.file(p[0], p[1], root.short(root.parent(p[0])), "In " + root.short(root.parent(p[0]))));
            }
        }
    }

    // Commands: what you ran before, then every program there is. What you type can always be run as it is.
    property var every: []             // { name, path }
    readonly property var commands: {
        const known = {}; for (const c of every) known[c.name] = c.path;
        const one = name => ({ key: "run:" + name, kind: "command", name: name, note: "", more: known[name.split(" ")[0]] ?? "Run as typed", look: "", symbol: "app-terminal" });
        if (text === "") return past.map(one).concat(every.filter(c => !past.includes(c.name)).map(c => one(c.name)));
        const mine = find.trim(), first = every.filter(c => c.name.toLowerCase().startsWith(text)).sort((a, b) => a.name.length - b.name.length), others = every.filter(c => c.name.toLowerCase().includes(text) && !c.name.toLowerCase().startsWith(text));
        const names = [...new Set(past.filter(c => c.toLowerCase().startsWith(text)).concat(first.concat(others).map(c => c.name)))].slice(0, 200);
        return names.map(one).concat(names.includes(mine) || (names.length > 0 && !/\s/.test(mine)) ? [] : [one(mine)]);
    }
    Process {
        id: programs
        command: ["sh", "-c", 'IFS=:; for d in $PATH; do find -L "$d" -maxdepth 1 -type f -executable -printf "%f\\t%p\\n" 2>/dev/null; done | grep "^[[:alnum:]]" | sort -u -t "\t" -k1,1']
        stdout: StdioCollector { onStreamFinished: if (text !== programs.last) { programs.last = text; root.every = text.split("\n").filter(l => l).map(l => l.split("\t")).map(p => ({ name: p[0], path: p[1] })); } }
        property string last: ""
    }
    function perform(line, seen) {
        past = [line].concat(past.filter(c => c !== line)).slice(0, 20); save();
        start(seen ? ["kitty", "--hold", shell, "-ic", line] : [shell, "-ic", line]);
    }

    // Sums. Only digits and signs are ever worked out.
    readonly property var sum: {
        const mine = text.replace(/^=/, "").replace(/×/g, "*").replace(/÷/g, "/").replace(/,/g, "").replace(/\^/g, "**");
        if (!/^[\d\s.+\-*\/()%]+$/.test(mine) || !/\d\s*[+\-*\/%]+\s*[\d(.\-]/.test(mine)) return [];
        try {
            const value = eval(mine), said = typeof value === "number" && isFinite(value) ? String(Number(value.toPrecision(12))) : "";
            return said === "" ? [] : [{ key: "sum", kind: "sum", name: said, note: "Sum", more: find.trim() + " =", look: "", symbol: "add" }];
        } catch (error) { return []; }
    }

    // What can be done. `stay` ones leave the launcher open; `quiet` ones do not count as opening the app.
    function actions(thing) {
        const k = thing.kind, path = thing.path;
        if (k === "app") {
            const e = thing.entry, mine = openBy[Apps.title(e.id)] ?? [];
            const run = what => () => start(e.runInTerminal ? ["kitty"].concat(what.command) : what.command, e.workingDirectory);
            return [{ text: "Open", run: run(e) }].concat(
                [...new Set(mine.map(place))].sort((a, b) => a - b).map(p => ({ text: "Go to " + p, quiet: true, run: () => go(mine.find(w => place(w) === p)) })),
                [...e.actions].map(a => ({ text: a.name.replace(/^(open|launch|start)( a| the)? /i, "").replace(/^./, c => c.toUpperCase()), run: run(a) })));
        }
        if (k === "window") return [{ text: "Go there", run: () => go(thing.window) }].concat(thing.window.workspace?.active ? [] : [{ text: "Bring here", run: () => bring(thing.window) }], [{ text: "Close", stay: true, run: () => Closing.close(thing.window) }]);
        if (k === "up") return [{ text: "Go back", stay: true, run: () => up() }];
        if (k === "folder") return [{ text: "Look inside", stay: true, run: () => { group = 1; enter(path); } }, { text: "Open", run: () => start(["xdg-open", path]) }, { text: "Terminal here", run: () => start(["kitty"], path) }, { text: "Copy path", run: () => start(["wl-copy", "--", path]) }];
        if (k === "file") return [{ text: "Open", run: () => start(["xdg-open", path]) }, { text: "Show in folder", run: () => start(["sh", "-c", 'dbus-send --session --print-reply --dest=org.freedesktop.FileManager1 /org/freedesktop/FileManager1 org.freedesktop.FileManager1.ShowItems array:string:"$1" string:"" || xdg-open "$2"', "sh", Clipboard.address(path), parent(path)]) },
            { text: "Copy", run: () => start(["sh", "-c", 'printf "%s\\r\\n" "$1" | wl-copy --type text/uri-list', "sh", Clipboard.address(path)]) }, { text: "Copy path", run: () => start(["wl-copy", "--", path]) }];
        if (k === "command") return [{ text: "Run in terminal", run: () => perform(thing.name, true) }, { text: "Run hidden", run: () => perform(thing.name, false) }];
        if (k === "event") return [{ text: "Show the day", run: () => Agenda.show(thing.event.first) }].concat(thing.event.video ? [{ text: "Join call", run: () => Agenda.join(thing.event) }] : [], [{ text: "Copy", run: () => Agenda.copy(thing.event) }]);
        if (k === "add") return [{ text: "Add", run: () => Agenda.add(thing.name, false) }];
        if (k === "settings") return [{ text: "Open", run: () => { if (thing.page === -2) Qt.callLater(Popouts.openFrom, "servers"); else Settings.show(thing.page); } }];
        if (k === "sum") return [{ text: "Copy", run: () => start(["wl-copy", "--", thing.name]) }];
        return [{ text: "Search the web", run: () => start(["sh", "-c", 'command -v firefox >/dev/null && exec firefox --search "$1"; exec xdg-open "https://duckduckgo.com/?q=$2"', "sh", find.trim(), encodeURIComponent(find.trim())]) }];
    }
    // Where an app is open, for its row and the line above its actions.
    function spots(thing) {
        const all = [...new Set((openBy[Apps.title(thing.id)] ?? []).map(place))].sort((a, b) => a - b).map(p => p === "scratchpad" ? "the scratchpad" : p);
        return all.length === 0 ? "" : "On " + (all.length > 1 ? all.slice(0, -1).join(", ") + " and " : "") + all[all.length - 1];
    }
    function note(thing) { return thing.kind === "app" ? spots(thing) : thing.note; }
    function details(thing) {
        if (thing.kind === "app") return spots(thing) !== "" ? "Open " + spots(thing).replace("On", "on") : thing.entry.genericName || thing.entry.comment || "Not open";
        if (thing.kind === "window") return Apps.brief(Apps.title(thing.look)) + ", " + thing.note.replace("On", "on") + (thing.urgent ? ", needs attention" : "");
        if (thing.kind === "up") return short(folder);
        return thing.kind === "web" ? "With your browser's search" : thing.more || "";
    }

    // How often each app is opened, where old habits fade, and the commands you ran.
    property var counts: ({})
    property var past: []
    function used(id) {
        const next = {};
        for (const key in counts) if (counts[key] > 0.2) next[key] = Math.round(counts[key] * 98) / 100;
        next[id] = (next[id] ?? 0) + 1; counts = next; save();
    }
    function save() { store.setText(JSON.stringify({ apps: counts, commands: past }) + "\n"); }
    FileView {
        id: store
        path: Config.folder + "/launcher.json"; printErrors: false
        onLoaded: { try { const data = JSON.parse(text()); root.counts = data.apps; root.past = data.commands; } catch (error) { rofi.path = rofi.place; } }
        onLoadFailed: rofi.path = rofi.place
    }
    // The first time, it starts from Rofi's counts, with your main four on top.
    FileView {
        id: rofi
        readonly property string place: root.home + "/.cache/rofi3.druncache"
        printErrors: false
        function begin(text) {
            const next = { "firefox": 29, "kitty": 28, "com.microsoft.VSCode": 27, "com.anthropic.Claude": 26 };
            for (const line of text.split("\n")) { const m = line.match(/^(\d+) (.+)\.desktop$/); if (m && !(m[2] in next)) next[m[2]] = Math.min(24, Number(m[1]) / 8); }
            root.counts = next;
        }
        onLoaded: begin(text())
        onLoadFailed: begin("")
    }

    // Every option has a wallpaper of its own, from a new handful each time it opens. They come straight
    // from your folder, and only those that are 16:9 already, so nothing is cut off. Huge files
    // are left out, since they are slow to load.
    property var library: []           // { path, quick }
    property var hand: []              // this time's
    property var dealt: ({})           // which option has which
    property int turns: 0
    function deal() {
        const last = new Set(hand.map(p => p.path)), fresh = library.filter(p => !last.has(p.path)), pool = fresh.length >= Config.launcher.pictures ? fresh : library.slice();
        const next = [];
        while (next.length < Config.launcher.pictures && pool.length > 0) next.push(pool.splice(Math.floor(Math.random() * pool.length), 1)[0]);
        // The first has no time to load ahead, so it is never a huge one.
        const first = next.findIndex(p => p.quick);
        if (first > 0) next.unshift(next.splice(first, 1)[0]);
        hand = next; dealt = {}; turns = 0;
    }
    // Handed out in the order you come to them, so neighbours differ.
    function pictureFor(thing) {
        if (!thing || hand.length === 0) return "";
        if (!(thing.key in dealt)) dealt[thing.key] = turns++ % hand.length;
        return Clipboard.address(hand[dealt[thing.key]].path);
    }
    // Looks through the folder at the start and after each use, so new wallpapers are in the next time.
    Process {
        id: gather
        command: [Quickshell.shellPath("scripts/pictures.sh"), "shapes", String(Math.round(Config.launcher.maxMb)), Config.session.pictures.replace(/^~/, root.home)]
        stdout: StdioCollector { onStreamFinished: { const found = text.split("\n").filter(l => l).map(l => ({ quick: l[0] === "1", path: l.slice(2) })); if (found.length > 0) root.library = found; } }
    }
    Connections { target: Config; function onLauncherTextChanged() { more.restart(); } function onSessionTextChanged() { root.library = []; more.restart(); } }
    Timer { id: more; interval: 1500; running: true; onTriggered: { if (gather.running) return restart(); gather.running = true; } }
}
