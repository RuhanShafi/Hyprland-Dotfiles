pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.theme

// Your events, from Calinator (github.com/smanookian/calinator). It does the syncing and sends the
// reminders; this only asks it what there is, and hands it new events. Without it, nothing shows.
Singleton {
    id: root
    property bool present: false
    property var events: []            // see read(), earliest first
    property var calendars: []         // { name, colour, writable, local }
    property bool online: false        // there is an account to sync
    property string problem: ""        // the last sync's, if it failed
    property double synced: 0          // when it last worked

    // Test copies of the shell have a calendar of their own.
    readonly property string test: Quickshell.env("CYBERACME_STATE") ?? ""
    // Its installer puts it in ~/.local/bin, which programs started by Hyprland do not look in.
    readonly property var program: ["env", "PATH=" + Quickshell.env("HOME") + "/.local/bin:" + Quickshell.env("PATH"), "calinator"]
    readonly property var base: test ? [...program, "--db", test + "/calendar.db"] : program
    SystemClock { id: clock; precision: SystemClock.Minutes }
    readonly property date now: clock.date
    readonly property string today: key(now)

    // ---- Days are named like 2027-01-31, so that a day is a day in every time zone.
    function key(d) { return d.getFullYear() + "-" + String(d.getMonth() + 1).padStart(2, "0") + "-" + String(d.getDate()).padStart(2, "0"); }
    function dayOf(name) { const [y, m, d] = name.split("-").map(Number); return new Date(y, m - 1, d); }
    function after(name, days) { const d = dayOf(name); d.setDate(d.getDate() + days); return key(d); }
    readonly property var days: {
        const out = {};
        for (const e of events) for (let d = e.first, i = 0; d <= e.last && i < 62; d = after(d, 1), i++) (out[d] = out[d] ?? []).push(e);
        return out;
    }
    function on(name) { return days[name] ?? []; }

    // ---- Asking. It takes a few milliseconds, so it simply asks again now and then.
    property string from: after(today, -70)
    property string to: after(today, 400)
    // Called with a month that is about to show.
    function need(d) { const a = key(new Date(d.getFullYear(), d.getMonth(), -7)), b = key(new Date(d.getFullYear(), d.getMonth() + 1, 8)); if (a < from) from = a; if (b > to) to = b; }
    onFromChanged: soon.restart()
    onToChanged: soon.restart()
    Timer { id: soon; interval: 30; onTriggered: root.refresh() }
    Timer { interval: 30000; repeat: true; running: root.present; onTriggered: root.refresh() }
    Timer { interval: 600000; repeat: true; running: !root.present; onTriggered: root.refresh() }
    function refresh() { if (!ask.running) ask.running = true; }
    Component.onCompleted: refresh()
    Process {
        id: ask
        property string last: ""
        command: ["sh", "-c", 'PATH="$HOME/.local/bin:$PATH"; command -v calinator >/dev/null || exit 3; a=$1; b=$2; shift 2; timeout 10 "$@" events list --from "$a" --to "$b" --json && printf "\\036" && timeout 5 "$@" calendars --json && printf "\\036" && timeout 5 "$@" accounts --json', "sh", root.from, root.to, ...root.base]
        stdout: StdioCollector { id: answer }
        onExited: code => {
            if (code !== 0) { root.present = root.present && code !== 3; return; }
            try {
                const [list, places, accounts] = answer.text.split("\x1e");
                root.status(JSON.parse(accounts));
                // Only when something changed, so that lists keep their place.
                if (list + places !== last || !root.present) { root.read(JSON.parse(list), JSON.parse(places)); last = list + places; }
            } catch (error) { return; }
            root.present = true;
        }
    }
    function status(accounts) {
        online = accounts.length > 0;
        problem = accounts.map(a => a.error).find(e => e) ?? "";
        synced = Math.min(...accounts.map(a => a.last_sync ? Date.parse(a.last_sync) : 0));
    }
    function read(list, places) {
        calendars = places.map((c, i) => ({ id: c.id, name: c.name, writable: !c.read_only, local: c.account === "local", usual: c.default, shown: c.shown }));
        // Two calendars of holidays often have the same day.
        const seen = new Set();
        events = list.map(e => {
            const start = e.all_day ? dayOf(e.start) : new Date(e.start), end = e.all_day ? dayOf(e.end) : new Date(e.end);
            const first = key(start), finish = e.all_day ? key(end) : key(new Date(Math.max(start.getTime(), end.getTime() - 1)));
            return { key: e.id + "@" + e.start, id: e.id, title: e.title || "No title", calendar: e.calendar, calendarId: e.calendar_id, allDay: e.all_day, start: start.getTime(), end: end.getTime(), first: first, last: finish < first ? first : finish,
                place: e.location ?? "", video: /^https:\/\//.test(e.video ?? "") ? e.video : "", notes: e.description ?? "", repeats: e.recurring, declined: e.my_status === "declined" };
        }).filter(e => !e.declined).sort((a, b) => a.first.localeCompare(b.first) || (b.allDay - a.allDay) || a.start - b.start)
            .filter(e => { const same = [e.title, e.start, e.end].join("\n"); return !seen.has(same) && seen.add(same); });
    }

    // ---- What an event looks and sounds like
    // The shell's own colours: your calendars first, then the ones you only follow.
    function colour(e) {
        const mine = calendars.filter(c => c.writable && !c.local).concat(calendars.filter(c => c.writable && c.local), calendars.filter(c => !c.writable));
        const at = mine.findIndex(c => c.id === e.calendarId);
        return at < 0 || !(mine[at].writable) ? Theme.steel : [Theme.accent, Theme.music, Theme.bone][at % 3];
    }
    function time(ms) { return Qt.formatTime(new Date(ms), "H:mm"); }
    function dayName(name) { return name === today ? "Today" : name === after(today, 1) ? "Tomorrow" : name === after(today, -1) ? "Yesterday" : ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"][dayOf(name).getDay()]; }
    function short(name) { return [today, after(today, 1)].includes(name) ? dayName(name) : Qt.formatDate(dayOf(name), "ddd d MMM"); }
    function when(e) { return short(e.first) + (e.allDay ? "" : ", " + time(e.start)); }
    function away(minutes) { return minutes < 60 ? minutes + " min" : Math.floor(minutes / 60) + " h" + (minutes % 60 ? " " + minutes % 60 + " min" : ""); }
    function live(e) { return !e.allDay && e.start <= now.getTime() && e.end > now.getTime(); }
    function over(e) { return e.allDay ? e.last < today : e.end <= now.getTime(); }

    // ---- What is next
    readonly property var upcoming: events.filter(e => !over(e))
    readonly property var next: events.find(e => !e.allDay && e.start > now.getTime() - 5 * 60000 && e.end > now.getTime()) ?? null
    readonly property int minutes: next ? Math.max(0, Math.ceil((next.start - now.getTime()) / 60000)) : 0
    // On the clock, a while before it starts and until five minutes in.
    readonly property bool near: next !== null && Config.calendar.soon > 0 && minutes <= Config.calendar.soon
    readonly property string countdown: !near ? "" : minutes === 0 ? "now" : away(minutes)
    // On the lock screen: what is on today, then the first thing after today. Finished ones make room first.
    readonly property var glance: {
        const none = { today: [], more: 0, next: null };
        if (!present || Config.lock.events === "off") return none;
        const all = on(today), left = all.filter(e => !over(e)), room = 4;
        const list = all.length <= room ? all : left.slice(0, room);
        return { today: list, more: Math.max(0, left.length - list.length), next: events.find(e => e.first > today) ?? null };
    }
    readonly property bool named: Config.lock.events === "title"

    // ---- New ones, in plain words
    readonly property var places: calendars.filter(c => c.writable && c.shown)
    // The one you picked, or the first that syncs, so that it also gets to your phone.
    readonly property var place: places.find(c => c.id === Config.calendar.add) ?? places.find(c => !c.local) ?? places[0] ?? null
    function nextPlace() { const at = places.indexOf(place); if (places.length > 1) Config.set("calendar.add", places[(at + 1) % places.length].id); }
    property string trouble: ""
    signal added(var event)
    function add(words, quietly) {
        const text = words.trim().replace(/^-+/, "");
        if (text === "" || make.running) return;
        trouble = ""; make.quietly = quietly ?? true; make.words = text;
        make.command = [...base, "events", "create", text, ...(place ? ["--calendar", place.id] : []), "--json"];
        make.running = true;
    }
    Process {
        id: make
        property bool quietly: true
        property string words: ""
        stdout: StdioCollector { id: made }
        stderr: StdioCollector { id: why }
        onExited: code => {
            if (code !== 0) {
                const said = why.text.trim().split("\n").pop().replace(/^calinator: /, "");
                root.trouble = said ? said[0].toUpperCase() + said.slice(1) : "It could not be added";
                if (!quietly) Quickshell.execDetached(["notify-send", "-a", "Calendar", "-h", "string:desktop-entry:calinator", "Not added", words + "\n" + root.trouble]);
                return;
            }
            let e = null; try { e = JSON.parse(made.text); e = Array.isArray(e) ? e[0] : e; } catch (error) {}
            root.refresh();
            root.added(e);
            if (!quietly) Quickshell.execDetached(["notify-send", "-a", "Calendar", "-h", "string:desktop-entry:calinator", e?.title ?? words, (e ? (e.all_day ? Qt.formatDate(root.dayOf(e.start), "dddd d MMMM") : Qt.formatDateTime(new Date(e.start), "dddd d MMMM, H:mm")) + ". " : "") + "Added to " + (root.place?.name ?? "your calendar")]);
            root.sync();
        }
    }

    // ---- Syncing now. Calinator's service does it every half a minute, so this is for when that is off, or you can't wait.
    readonly property bool syncing: send.running
    property bool again: false         // asked while one was running
    function sync() { if (test) return; if (send.running) again = true; else send.running = true; }
    function freshen() { refresh(); if (online && Date.now() - synced > 120000) sync(); }
    readonly property string state: syncing ? "Syncing" : problem ? "Not synced: " + problem : !online ? "Not synced with an account" : synced === 0 ? "Not synced yet"
        : now.getTime() - synced < 60000 ? "Synced just now" : "Synced " + away(Math.floor((now.getTime() - synced) / 60000)) + " ago"
    Process { id: send; command: ["timeout", "90", ...root.base, "sync"]; onExited: { root.refresh(); if (root.again) { root.again = false; send.running = true; } } }

    // ---- The rest
    property string picked: ""         // the day the calendar panel should open on
    function show(name) { picked = name; if (Popouts.current !== "calendar") Popouts.openFrom("calendar"); }
    function join(e) { if (e.video) Quickshell.execDetached(["xdg-open", e.video]); }
    function copy(e) { Quickshell.execDetached(["wl-copy", "--", [e.title, e.allDay ? Qt.formatDate(dayOf(e.first), "dddd d MMMM yyyy") : Qt.formatDateTime(new Date(e.start), "dddd d MMMM yyyy, H:mm") + " to " + time(e.end), e.place, e.video].filter(t => t).join("\n")]); }
    function app() { Quickshell.execDetached(["kitty", "--class", "calinator", ...base]); }

    // Calinator's own service, which syncs and reminds you while its window is closed.
    property bool service: false
    function check() { running.running = true; }
    function setService(on) { if (test || change.running) return; change.command = [...program, "daemon", on ? "--install" : "--uninstall"]; change.running = true; }
    onPresentChanged: if (present) check()
    Process { id: running; command: ["systemctl", "--user", "is-active", "--quiet", "calinator.service"]; onExited: code => root.service = code === 0 }
    Process { id: change; onExited: root.check() }
}
