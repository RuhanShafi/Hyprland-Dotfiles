pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.config

// Clipboard history: whether the page is open, everything copied, and pasting it.
// It is kept in memory and gone when you log out, except what is pinned. See scripts/clipboard.py.
Singleton {
    id: root
    property bool open: false
    property bool present: false       // stays true while it breaks up
    property string screen: ""
    property string find: ""
    property string chosen: ""         // id
    property int act: 0                // which of its actions
    property string saved: ""          // the one just saved as a file
    property string problem: ""
    property var now: new Date()

    property var all: []
    property bool secret: false        // a password is on the clipboard right now. It is never stored.
    readonly property var secretItem: ({ id: "secret", kind: "secret", app: "", when: now.getTime(), text: "Hidden password", pinned: false })
    readonly property var list: {
        const words = find.toLowerCase().split(/\s+/).filter(w => w), whole = (secret ? [secretItem] : []).concat(all);
        if (words.length === 0) return whole;
        return whole.filter(i => { const text = [i.text, title(i), Apps.brief(Apps.title(i.app)), i.pinned ? "pinned" : ""].join(" ").toLowerCase(); return words.every(w => text.includes(w)); });
    }
    readonly property var item: list.find(i => i.id === chosen) ?? list[0] ?? null
    readonly property string current: item?.id ?? "" // `chosen`, or the first if that has gone

    // The window it pastes into: the one in use when this opened.
    property string target: ""
    property string targetApp: ""

    function show() {
        const here = Popouts.focused();
        if (open || here === "" || Session.open) return;
        Popouts.close(); Overview.leave(); Shortcuts.close(); Launcher.close(); Settings.close(); gone.stop();
        // Right after a start, Hyprland has not said which window is active, but the window itself has.
        const window = Hyprland.toplevels.values.find(w => w.wayland?.activated) ?? Hyprland.activeToplevel, used = window && window.workspace?.active;
        target = used ? window.address : ""; targetApp = used ? window.wayland?.appId || Overview.app(window) : "";
        send(["list"]); // files may have gone since
        now = new Date(); find = saved = problem = ""; act = 0; chosen = (secret ? secretItem : all[0])?.id ?? "";
        screen = here; open = present = true;
    }
    function close() { if (!open) return; open = false; gone.restart(); }
    function toggle() { if (open) close(); else show(); }
    Timer { id: gone; interval: 420 * Math.max(1, Config.motion.speed); onTriggered: root.present = false }
    Connections {
        target: Hyprland
        enabled: root.open
        function onRawEvent(event) { if (["workspacev2", "activespecial"].includes(event.name)) root.close(); }
    }

    function choose(id) { if (id === current) return; chosen = id; act = 0; problem = ""; }
    function search(text) { find = text.replace(/^\s+/, ""); chosen = list[0]?.id ?? ""; act = 0; }

    // What it is
    readonly property var link: /^https?:\/\/\S+$/i
    function kind(item) {
        if (item.kind === "files" && item.pictures?.length > 0) return item.pictures.length > 1 ? "pictures" : "image";
        if (item.kind !== "text") return item.kind;
        const text = item.text.trim();
        if (/^#([0-9a-f]{3}|[0-9a-f]{4}|[0-9a-f]{6}|[0-9a-f]{8})$/i.test(text)) return "colour";
        if (link.test(text)) return "link";
        const symbol = Apps.symbol(item.app), signs = (text.match(/[{}();=<>\[\]$|]/g) ?? []).length;
        return item.lines > 1 && (symbol === "app-code" || signs / text.length > (symbol === "app-terminal" ? 0.015 : 0.04)) ? "code" : "text";
    }
    function title(item) { return ({ image: "Picture", pictures: "Pictures", files: item.lines > 1 ? "Files" : "File", secret: "Password", colour: "Colour", link: "Link", code: "Code", text: "Text" })[kind(item)]; }
    // The web puts transparency last, Qt first.
    function colour(item) {
        let c = item.text.trim().slice(1);
        if (c.length < 6) c = c.split("").map(x => x + x).join("");
        return "#" + (c.length === 8 ? c.slice(6) + c.slice(0, 6) : c);
    }
    function ago(when) {
        const minutes = Math.max(0, Math.floor((now.getTime() - when) / 60000));
        if (minutes < 1) return "Just now";
        if (minutes < 60) return minutes + " min";
        return minutes < 1440 ? Math.floor(minutes / 60) + " h" : minutes < 2880 ? "1 day" : Math.floor(minutes / 1440) + " days";
    }
    function address(path) { return "file://" + path.split("/").map(encodeURIComponent).join("/"); }
    function names(item) { return item.text.split("\n").map(p => p.replace(/\/$/, "").split("/").pop()); }
    // Where to load a picture from: our copy, or the file that was copied.
    function file(item) { return item.pictures?.length > 0 ? address(item.pictures[0]) : item.kind === "image" ? "file://" + (item.pinned ? pins : folder) + "/" + item.file : ""; }
    function details(item) {
        const size = item.bytes >= 1048576 ? (item.bytes / 1048576).toFixed(1) + " MB" : Math.max(1, Math.round((item.bytes ?? 0) / 1024)) + " KB";
        if (item.kind === "secret") return "Not kept in the history";
        if (item.kind === "image") return item.width + " × " + item.height + ", " + size;
        if (kind(item) === "image") return item.width + " × " + item.height + ", " + names(item)[0];
        if (item.kind === "files") return item.lines === 1 ? "1 item" : item.lines + " items";
        return (item.lines > 1 ? item.lines + " lines, " : "") + item.characters + (item.characters === 1 ? " character" : " characters");
    }

    // What can be done with it
    function actions(item) {
        if (!item) return [];
        const out = target !== "" ? ["Paste"] : [];
        if (item.kind === "secret") return out.concat(["Forget"]);
        out.push("Copy");
        if (item.kind === "image") out.push(saved === item.id ? "Saved" : "Save as file");
        if (kind(item) === "link") out.push("Open link");
        return out.concat([item.pinned ? "Unpin" : "Pin", "Delete"]);
    }
    function nextAct(by) { const n = actions(item).length; if (n > 0) act = (act + by + n) % n; }
    function enter() { if (item) run(item, actions(item)[act]); }
    function run(item, what) {
        problem = "";
        if (what === "Paste") { close(); if (item.kind === "secret") paste(item); else put(item, true); }
        else if (what === "Copy") { put(item, false); close(); }
        else if (what === "Forget") { Quickshell.execDetached(["wl-copy", "--clear"]); secret = false; }
        else if (what === "Open link") { Quickshell.execDetached(["xdg-open", item.text.trim()]); close(); }
        else if (what === "Save as file") { saved = item.id; send(["save", item.id]); }
        else if (what === "Pin" || what === "Unpin") send(["pin", item.id]);
        else if (what === "Delete") {
            const at = list.findIndex(i => i.id === item.id), next = list[at + 1] ?? list[at - 1];
            all = all.filter(i => i.id !== item.id);
            if (next) choose(next.id);
            send(["remove", item.id]);
        }
    }
    // What the window gets: a picture itself, except that a file manager gets the file and a terminal its path.
    function form(item) {
        const symbol = Apps.symbol(targetApp);
        if (item.kind === "image") return "image";
        if (item.kind !== "files" || symbol === "app-files") return "";
        return symbol === "app-terminal" ? "path" : kind(item) === "image" ? "image" : "";
    }
    function pastes(item) {
        const what = item.kind !== "files" ? "" : form(item) === "path" ? (item.lines > 1 ? "the paths " : "the path ") : form(item) === "image" ? "the picture " : item.lines > 1 ? "the files " : "the file ";
        return "Pastes " + what + "into " + Apps.brief(Apps.title(targetApp));
    }
    function put(item, then) { copier.item = item; copier.then = then; copier.command = tool.concat(["copy", item.id, then ? form(item) : item.kind === "image" ? "image" : ""]); copier.running = true; }
    Process {
        id: copier
        property var item: null
        property bool then: false
        onExited: code => { if (code === 0 && then) root.paste(item); else if (code !== 0) console.warn("clipboard: could not copy that again"); }
    }
    // Presses the paste keys once the window has the keyboard back.
    function paste(item) {
        const shift = Apps.symbol(targetApp) === "app-terminal" && item.kind !== "image";
        press.keys = shift ? "CTRL SHIFT" : "CTRL"; press.restart();
    }
    Timer { id: press; interval: 140; property string keys: ""; onTriggered: if (root.target !== "") Hyprland.dispatch(`hl.dsp.send_shortcut({ mods = '${keys}', key = 'V', window = 'address:0x${root.target}' })`) }

    // Forgets everything that is not pinned.
    function clear() { all = all.filter(i => i.pinned); send(["clear"]); }

    // The history itself
    readonly property string test: Quickshell.env("CYBERACME_STATE") ?? ""
    readonly property string folder: (test || Quickshell.env("XDG_RUNTIME_DIR") + "/cyberacme") + "/clipboard"
    readonly property string pins: Config.folder + "/pinned"
    readonly property var tool: [Quickshell.shellPath("scripts/clipboard.py"), folder, pins, String(Config.clipboard.keep)]
    property int turn: -1
    function read(line) {
        try {
            const data = JSON.parse(line);
            if (data.problem) { problem = data.problem; saved = ""; }
            if (data.turn < turn) return; // an older answer that came late
            turn = data.turn; secret = data.private;
            if (JSON.stringify(data.items) !== JSON.stringify(all)) all = data.items;
        } catch (error) { console.warn("clipboard: " + error.message); }
    }
    property var waiting: []
    function send(command) { waiting = waiting.concat([command]); next(); }
    function next() { if (work.running || waiting.length === 0) return; work.command = tool.concat(waiting[0]); waiting = waiting.slice(1); work.running = true; }
    Process { id: work; stdout: SplitParser { onRead: line => root.read(line) } onExited: root.next() }
    Component.onCompleted: send(["list"])

    // Hears about everything copied. Ends with the shell.
    Process {
        id: watcher
        running: true
        command: ["setpriv", "--pdeathsig", "TERM", "wl-paste", "--watch"].concat(root.tool, ["add"])
        stdout: SplitParser { onRead: line => root.read(line) }
        onExited: again.start()
    }
    Timer { id: again; interval: 5000; onTriggered: watcher.running = true }
}
