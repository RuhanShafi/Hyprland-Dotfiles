pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Notifications as Server
import qs.config

// The shell's own notification service: receives, keeps, silences and answers.
// modules/notifications draws the pop-ups, modules/popouts/Notifications.qml the list.
Singleton {
    id: root
    property bool ready: false
    property var list: []              // newest first
    property var popups: []            // on screen now, newest first
    readonly property var fresh: list.filter(e => !e.seen)
    readonly property var earlier: list.filter(e => e.seen)
    readonly property int count: fresh.length
    property string screen: ""         // where the pop-ups are
    property real stack: 0             // how far up from the bottom they reach
    property var answering: null       // the one to reply to when the list opens

    // Silence: 0 is off, -1 is until switched off, anything else is when it ends. Urgent ones still pop up.
    readonly property real until: Config.notifications.silence
    readonly property bool silenced: until !== 0
    function morning() {
        const [h, m] = Config.notifications.morning.split(":").map(Number), at = new Date();
        at.setHours(h || 0, m || 0, 0, 0);
        if (at.getTime() <= Date.now()) at.setDate(at.getDate() + 1);
        return at.getTime();
    }
    function silence(end) { Config.set("notifications.silence", end); }
    function toggleSilence() { silence(silenced ? 0 : -1); }
    // Checks the clock rather than counting, so it is right after sleep.
    Timer { interval: 10000; repeat: true; triggeredOnStart: true; running: root.until > 0; onTriggered: if (Date.now() >= root.until) root.silence(0) }

    // Rules for each app: "popup" (the default), "list" for only the list, or "off".
    readonly property var rules: Config.notifications.rules
    function rule(app) { return ["list", "off"].includes(rules[app]) ? rules[app] : "popup"; }
    function setRule(app, value) {
        const next = Object.assign({}, rules);
        if (value === "popup") delete next[app]; else next[app] = value;
        Config.set("notifications.rules", next);
    }
    readonly property var apps: {
        const names = {};
        for (const e of list) names[e.app] = names[e.app] ?? e.name;
        for (const app in rules) names[app] = names[app] ?? app;
        return Object.keys(names).sort((a, b) => names[a].localeCompare(names[b])).map(app => ({ app: app, name: names[app] }));
    }

    Server.NotificationServer {
        keepOnReload: false
        persistenceSupported: true; actionsSupported: true; imageSupported: true; inlineReplySupported: true
        onNotification: n => root.receive(n)
    }
    // swaync may have been started first, by an app that could not wait. The server above takes over as it stops.
    // Test copies of the shell leave it alone.
    Process { running: !Quickshell.env("CYBERACME_STATE"); command: ["systemctl", "--user", "stop", "swaync.service"] }

    // One notification, kept after the app that sent it has gone.
    Component {
        id: maker
        Scope {
            id: entry
            property var n: null       // the live one, needed to answer
            property string app: ""    // for rules, symbols and windows
            property string name: ""
            property string title: ""
            property string body: ""
            property string image: ""
            property real time: Date.now()
            property bool critical: false
            property bool low: false
            property bool brief: false // asked not to be kept
            property bool seen: false
            property bool up: false    // on screen as a pop-up
            property bool gone: false
            property int stamp: 0      // changes when the pop-up should start its time again
            readonly property var all: n ? Array.from(n.actions) : []
            readonly property var main: all.find(a => a.identifier === "default") ?? null
            readonly property var actions: all.filter(a => a.identifier !== "default" && a.text !== "")
            readonly property bool reply: n?.hasInlineReply ?? false
            readonly property string hint: n?.inlineReplyPlaceholder || "Reply here"
            readonly property string code: root.codeIn(title + " " + body)
            readonly property bool opens: main !== null || root.windowOf(app) !== null

            function copy() {
                const id = n.desktopEntry || n.appName;
                app = /^(notify-send)?$/.test(id) ? "system" : id.toLowerCase();
                name = app === "system" ? "System" : n.appName || DesktopEntries.byId(n.desktopEntry)?.name || id;
                title = root.clean(n.summary, 200); body = root.clean(n.body, 1200);
                critical = n.urgency === Server.NotificationUrgency.Critical; low = n.urgency === Server.NotificationUrgency.Low;
                // Pictures only. App icons are drawn as the shell's own symbols.
                image = /^image:\/\/icon/.test(n.image) ? "" : n.image;
                brief = n.transient;
            }
            // The app changed it in place.
            function changed() { if (n && (n.summary !== title || n.body !== body)) { copy(); time = Date.now(); root.arrive(entry); } }
            Connections {
                target: entry.n
                function onSummaryChanged() { soon.restart(); }
                function onBodyChanged() { soon.restart(); }
                function onClosed(reason) { entry.n = null; root.forget(entry); }
            }
            Timer { id: soon; interval: 50; onTriggered: entry.changed() }
            onUpChanged: if (up) fade.stop(); else fade.restart()
            // As long as it takes to break up.
            Timer { id: fade; interval: 260 * Math.max(1, Config.motion.speed); onTriggered: { root.popups = root.popups.filter(e => e !== entry); if (entry.brief && !entry.gone) root.dismiss(entry); } }
        }
    }

    // Some apps send markup without being asked to. Everything is shown as plain text.
    function clean(text, most) {
        const marks = { amp: "&", lt: "<", gt: ">", quot: "\"", apos: "'", nbsp: " ", "#39": "'" };
        return text.replace(/<br\s*\/?>/gi, "\n").replace(/<\/?(b|i|u|a|p|img|span|font|strong|em|tt)(\s[^>]*)?\/?>/gi, "")
            .replace(/&(amp|lt|gt|quot|apos|nbsp|#39);/g, (all, mark) => marks[mark]).replace(/\n{2,}/g, "\n").trim().slice(0, most);
    }
    function codeIn(text) {
        if (!/\b(code|otp|2fa|verif\w*|passcode|one.time)\b/i.test(text)) return "";
        return (text.match(/(?:^|[\s:])(?:[A-Z]-)?(\d{3}[- ]\d{3}|\d{4,8})(?=$|[\s.,])/)?.[1] ?? "").replace(/[- ]/, "");
    }
    function windowOf(app) {
        const last = s => s.toLowerCase().split(".").pop();
        return ToplevelManager.toplevels.values.find(t => t.appId && last(t.appId) === last(app)) ?? null;
    }

    function receive(n) {
        const entry = maker.createObject(root, { n: n });
        entry.copy();
        if (rule(entry.app) === "off") { entry.n = null; entry.destroy(); return; }
        n.tracked = true;
        arrive(entry);
    }
    function arrive(entry) {
        entry.seen = false;
        if (!entry.brief) {
            list = [entry, ...list.filter(e => e !== entry)];
            list.slice(Config.notifications.keep).forEach(e => dismiss(e));
        }
        const pops = Popouts.current !== "notifications" && (entry.critical || (!silenced && rule(entry.app) === "popup" && (Config.standby.popups || !Standby.open)));
        if (!pops) { if (entry.brief) dismiss(entry); return; }
        if (!popups.some(e => e.up)) screen = Quickshell.screens.find(s => s.name === Popouts.focused())?.name ?? Quickshell.screens[0]?.name ?? "";
        entry.stamp++; entry.up = true;
        popups = [entry, ...popups.filter(e => e !== entry)];
        // The oldest make room. They stay in the list.
        popups.filter(e => e.up && !e.critical).slice(Config.notifications.popups).forEach(e => e.up = false);
    }
    // Takes it away for good, and tells the app.
    function dismiss(entry) { if (entry.n) entry.n.dismiss(); else forget(entry); }
    function forget(entry) {
        if (entry.gone) return;
        entry.gone = true;
        if (answering === entry) answering = null;
        list = list.filter(e => e !== entry);
        entry.up = false; entry.destroy(1000);
    }
    function clear() { [...list].forEach(e => dismiss(e)); }
    function hidePopups() { popups.forEach(e => e.up = false); }
    function markSeen() { list.forEach(e => e.seen = true); }

    // Opens what it is about: the app's own action, then its window.
    function open(entry) {
        const main = entry.main, app = entry.app;
        entry.seen = true; entry.up = false;
        if (main) main.invoke();
        windowOf(app)?.activate();
        Popouts.close();
    }
    function act(entry, action) { entry.seen = true; entry.up = false; action.invoke(); }
    function answer(entry, text) { if (text.trim() !== "" && entry.reply) { entry.seen = true; entry.n.sendInlineReply(text.trim()); } }
    function copyCode(entry) { Quickshell.execDetached(["wl-copy", "--", entry.code]); entry.seen = true; entry.up = false; }

    // Kept over a restart of the shell, in memory only: this folder is private and empties when you log out.
    readonly property string folder: Quickshell.env("CYBERACME_STATE") || Quickshell.env("XDG_RUNTIME_DIR")
    readonly property var saved: list.map(e => ({ app: e.app, name: e.name, title: e.title, body: e.body, time: e.time, critical: e.critical, seen: e.seen }))
    onSavedChanged: if (ready) save.restart()
    Timer { id: save; interval: 400; onTriggered: file.setText(JSON.stringify(root.saved)) }
    FileView {
        id: file
        path: root.folder + "/cyberacme-notifications.json"
        printErrors: false; blockLoading: true
        onLoaded: {
            if (root.ready) return;
            try { root.list = [...root.list, ...JSON.parse(text()).map(e => maker.createObject(root, e))]; } catch (error) {}
            root.ready = true;
        }
        onLoadFailed: root.ready = true
    }
}
