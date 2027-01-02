import QtQuick
import Quickshell
import qs.theme
import qs.config
import qs.components
import qs.services as S

// Everything that serves something, and the one you picked, with its log.
Sections {
    id: root
    name: "servers"
    parts: ({ list: everything, details: details, log: log })
    gone: logs ? ({}) : ({ log: "Shows for a server or a container" })
    readonly property bool logs: kind === "group" || kind === "local"
    Component.onCompleted: { S.Servers.wanted = true; choose(); }
    Component.onDestruction: S.Servers.wanted = false

    // ---- The list: headings, and a line for each
    readonly property var rows: {
        const s = S.Servers, out = [], head = (t) => out.push({ id: "h:" + t, head: t });
        if (s.local.length > 0) { head("On this computer"); for (const l of s.local) out.push({ id: l.id, kind: "local", it: l }); }
        if (s.groups.length + s.unused.length > 0) { head("Docker"); for (const g of s.groups) out.push({ id: g.id, kind: "group", it: g }); if (s.unused.length > 0) out.push({ id: "unused", kind: "unused", it: s.unused }); }
        if (s.units.length > 0) { head("Services"); for (const u of s.units) out.push({ id: u.id, kind: "unit", it: u }); }
        return out;
    }
    property string chosenId: ""
    readonly property var row: rows.find(r => r.id === chosenId) ?? null
    readonly property var it: row?.it ?? null
    readonly property string kind: row?.kind ?? ""
    onRowsChanged: if (!rows.some(r => r.id === chosenId)) choose()
    // Whatever needs you comes first.
    function choose() { const all = rows.filter(r => !r.head), bad = all.find(r => r.kind === "group" && r.it.parts.some(p => p.state === "broken")); pick((bad ?? all[0])?.id ?? ""); }
    function pick(id) { if (id === chosenId) return; chosenId = id; partId = ""; chosen(); }

    signal chosen()

    // ---- The part whose log shows
    property string partId: ""
    readonly property var pieces: row?.kind === "group" ? row.it.parts : []
    readonly property var part: pieces.find(p => p.id === partId) ?? pieces.find(p => p.state === "broken") ?? pieces.find(p => p.runs) ?? pieces[0] ?? null
    readonly property string wantLog: row?.kind === "group" ? part?.id ?? "" : row?.kind === "local" && row.it.log ? row.id : ""
    onWantLogChanged: S.Servers.follow(wantLog)

    function colour(r) {
        if (r.kind === "local") return Theme.acid;
        if (r.kind === "group") return r.it.parts.some(p => p.state === "broken") ? Theme.signal : r.it.parts.some(p => p.state === "starting" || S.Servers.busy[p.id]) ? Theme.accent : r.it.parts.some(p => p.runs) ? Theme.acid : Theme.steel;
        return r.kind === "unit" && r.it.broken ? Theme.signal : r.kind === "unit" && r.it.on ? Theme.acid : Theme.steel;
    }
    function detail(r) {
        if (r.kind === "local") return S.Servers.busy[r.id] ? "Stopping" : S.Servers.failed[r.id] || r.it.kind + (S.Servers.now - r.it.since < 60000 ? ", just started" : ", for " + S.Servers.length(r.it.since));
        if (r.kind === "unused") return "Not started in a week";
        if (r.kind === "unit") return r.it.broken ? "Failed" : r.it.on ? "On" : "Off";
        const all = r.it.parts, on = all.filter(p => p.runs && p.state !== "broken").length, bad = all.filter(p => p.state === "broken").length;
        if (S.Servers.busy[r.id]) return ({ start: "Starting", stop: "Stopping", restart: "Restarting" })[S.Servers.busy[r.id]];
        if (all.length === 1) return S.Servers.state(all[0]);
        return bad > 0 ? bad + " crashed" + (on > 0 ? ", " + on + " running" : "") : all.some(p => p.state === "starting") ? "Starting" : on === all.length ? (on === 2 ? "Both running" : "All " + on + " running") : on > 0 ? on + " of " + all.length + " running" : S.Servers.state(all.slice().sort((a, b) => b.ended - a.ended)[0]);
    }
    // The way in: a web page rather than a database, and the part nothing else needs, which is usually what you look at.
    function door(r) {
        if (r.kind !== "group") return r.kind === "local" ? r.it : null;
        const needed = [].concat(...r.it.parts.map(p => p.needs));
        return [].concat(...r.it.parts.map(p => p.ports.map(o => ({ port: o.port, who: o.who, web: o.web, last: !needed.includes(p.title) })))).sort((a, b) => b.web - a.web || b.last - a.last)[0] ?? null;
    }
    function runs(r) { return r.kind === "local" || (r.kind === "group" && r.it.parts.some(p => p.runs)); }

    component Key: Press { height: 40; base: Theme.tile }
    component Small: Label { font.pixelSize: 13; color: Theme.quiet }

    Component {
        id: everything
        Item {
            id: box
            implicitHeight: Math.min(600, 44 + lines.height)
            Label { x: -2; role: "display"; font.pixelSize: 32; text: "Servers" }
            Small { anchors.right: parent.right; y: 13; font.pixelSize: 14; text: S.Servers.count === 0 ? "" : S.Servers.count + " running" }
            Flickable {
                y: 44; width: box.width + 4; height: box.height - y; contentHeight: lines.height; clip: true; interactive: contentHeight > height; boundsBehavior: Flickable.StopAtBounds
                Column {
                    id: lines
                    width: box.width; spacing: 6
                    Repeater {
                        model: root.rows.length
                        Item {
                            id: entry
                            required property int index
                            readonly property var r: root.rows[index] ?? { id: "", head: " " }
                            readonly property bool head: r.head !== undefined
                            readonly property var gate: head ? null : root.door(r)
                            readonly property bool picked: !head && r.id === root.chosenId
                            width: box.width; height: head ? 30 : 52
                            Label { visible: entry.head; y: 8; role: "display"; font.pixelSize: 17; text: entry.r.head ?? "" }
                            Press {
                                id: line
                                visible: !entry.head; anchors.fill: parent; bare: true; selected: entry.picked; activeFocusOnTab: visible
                                onPressed: root.pick(entry.r.id)
                                Rectangle { x: 14; y: 20; width: 12; height: 12; readonly property color c: entry.head ? Theme.steel : root.colour(entry.r); color: (entry.picked || line.lit) && c !== Theme.signal ? Theme.ink : c }
                                Label { x: 40; y: 8; width: box.width - 172; role: "display"; font.pixelSize: 16; color: line.front; text: entry.head ? "" : entry.r.kind === "unused" ? entry.r.it.length + " unused" : entry.r.it.name }
                                Label { x: 40; y: 30; width: box.width - (entry.gate ? 148 : 62); font.pixelSize: 13; color: line.soft; text: entry.head ? "" : root.detail(entry.r) }
                                // Gives its place to the stop button while you point at it.
                                Row {
                                    visible: entry.gate !== null && !stop.visible; anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter } spacing: 12
                                    Label { font { bold: true; pixelSize: 16 } text: entry.gate?.port ?? ""; color: line.front }
                                    Glyph { width: 18; height: 18; name: entry.gate?.who === "network" ? "wifi" : entry.gate?.who === "tailscale" ? "vpn" : "monitor"; color: line.front }
                                }
                            }
                            Press {
                                id: stop
                                visible: !entry.head && root.runs(entry.r) && !S.Servers.busy[entry.r.id] && (line.hovered || hovered); activeFocusOnTab: false
                                anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } width: 74; height: 36; size: 13; base: Theme.ink; danger: true; text: "Stop"; onPressed: S.Servers.act("stop", entry.r.id)
                            }
                        }
                    }
                }
            }
        }
    }
    // ---- The one you picked
    Component {
        id: details
        Build {
            id: side
            from: Qt.vector2d(0, 1)
            Connections { target: root; function onChosen() { side.again(); } }
            implicitHeight: root.row === null ? nothing.height + 20 : root.kind === "group" ? 90 + cards.height : root.kind === "local" ? 202 : root.kind === "unit" ? 90 + note.height : 400
            // Nothing at all
            Column {
                id: nothing
                visible: root.row === null; y: 4; width: parent.width; spacing: 14
                Label { role: "display"; font.pixelSize: 26; text: "Nothing is running" }
                Label { width: 520; role: "text"; wrapMode: Text.WordWrap; lineHeight: 1.3; color: Theme.quiet; text: "Start a server in a terminal, such as npm run dev, and it shows up here by itself." + (!Config.servers.docker ? " Docker is switched off in the settings." : S.Servers.docker ? "" : " Docker is not running.") }
            }
            Item {
                visible: root.row !== null; anchors.fill: parent
                readonly property var gate: root.row ? root.door(root.row) : null
                id: about
                Label { y: 2; width: about.width - keys.width - 10; role: "display"; font.pixelSize: 26; minimumPixelSize: 16; fontSizeMode: Text.HorizontalFit; text: root.kind === "unused" ? "Unused containers" : root.it?.name ?? "" }
                Row {
                    id: keys
                    anchors.right: parent.right; spacing: 6
                    readonly property string id: root.row?.id ?? ""
                    readonly property string busy: S.Servers.busy[id] ?? ""
                    readonly property bool on: root.row !== null && root.runs(root.row)
                    readonly property bool whole: root.pieces.length > 0 && root.pieces.every(p => p.runs)
                    Key { visible: about.gate !== null && about.gate.web; width: 84; text: "Open"; base: Theme.bone; onPressed: S.Servers.visit(root.kind === "local" ? root.it.url : S.Servers.link(about.gate)) }
                    Key { visible: root.kind === "group" && !keys.whole; width: 96; enabled: keys.busy === ""; text: root.pieces.length > 1 ? "Start all" : "Start"; onPressed: S.Servers.act("start", keys.id) }
                    Key { visible: root.kind === "group" && keys.whole; width: 90; enabled: keys.busy === ""; text: "Restart"; onPressed: S.Servers.act("restart", keys.id) }
                    Key { visible: root.kind === "local" && root.it && S.Servers.windowOf(root.it) !== null; width: 128; text: "Its terminal"; onPressed: S.Servers.goTo(root.it) }
                    // Some do not listen to being asked.
                    Key { visible: keys.on; width: 90; danger: true; enabled: keys.busy === ""; text: root.pieces.length > 1 ? "Stop all" : S.Servers.failed[keys.id] && root.kind === "local" ? "Force" : "Stop"; onPressed: S.Servers.act(text === "Force" ? "kill" : "stop", keys.id) }
                    Key { visible: root.kind === "unit"; width: 106; text: root.it?.on ? "Turn off" : "Turn on"; danger: root.it?.on ?? false; onPressed: S.Servers.unit(root.it) }
                }
                // Who can reach it, and where. Click to copy.
                Row {
                    y: 42; spacing: 18; visible: about.gate !== null
                    Reach { who: about.gate?.who ?? "here"; anchors.verticalCenter: parent.verticalCenter }
                    Press {
                        id: where
                        readonly property string address: root.kind === "local" ? root.it?.address ?? "" : about.gate ? "localhost:" + about.gate.port : ""
                        property bool copied: false
                        height: 24; width: words.implicitWidth + 16; bare: true; base: Theme.panel; onPressed: { S.Servers.copy("http://" + address); copied = true; calm.restart(); }
                        Timer { id: calm; interval: 1500; onTriggered: where.copied = false }
                        Label { id: words; x: 8; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 13; color: where.lit ? Theme.ink : Theme.accent; text: where.copied ? "Copied" : where.address }
                    }
                }
                Small { y: 46; visible: about.gate === null; width: 540; text: root.row === null ? "" : root.kind === "group" ? (keys.on ? "No ports open to this computer" : root.detail(root.row)) : root.kind === "unit" ? root.it?.about ?? "" : root.kind === "unused" ? "Started once, and not in the last week" : "" }
                Small { y: 68; visible: text !== ""; width: 540; color: Theme.signal; text: S.Servers.failed[root.row?.id ?? ""] ?? S.Servers.failed[root.part?.id ?? ""] ?? "" }

                // ---- Parts of a project, two beside each other
                Flickable {
                    id: cards
                    visible: root.kind === "group"
                    readonly property int across: root.pieces.length > 1 ? 2 : 1
                    readonly property int lines: Math.ceil(root.pieces.length / across)
                    y: 90; width: about.width + 3; height: lines > 2 ? 250 : lines * 124 - 12; contentHeight: lines * 124 - 12; clip: true; interactive: contentHeight > height; boundsBehavior: Flickable.StopAtBounds
                    Repeater {
                        model: root.kind === "group" ? root.pieces.length : 0
                        Rectangle {
                            id: card
                            required property int index
                            readonly property var p: root.pieces[index] ?? { id: "", title: "", state: "off", runs: false, ports: [] }
                            readonly property bool picked: cards.across > 1 && p.id === root.part?.id
                            readonly property var load: S.Servers.load[p.id]
                            readonly property string busy: S.Servers.busy[p.id] ?? ""
                            x: index % cards.across * (about.width + 12) / 2; y: Math.floor(index / cards.across) * 124; width: cards.across > 1 ? (about.width - 12) / 2 : about.width; height: 112
                            color: over.containsMouse && cards.across > 1 ? Theme.line : Theme.tile; border { width: picked ? 3 : 0; color: Theme.acid }
                            MouseArea { id: over; anchors.fill: parent; enabled: cards.across > 1; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.partId = card.p.id }
                            Rectangle { x: 16; y: 18; width: 12; height: 12; color: card.p.state === "broken" ? Theme.signal : card.busy || card.p.state === "starting" ? Theme.accent : card.p.runs ? Theme.acid : Theme.steel }
                            Label { x: 40; y: 13; width: card.width - 56; role: "display"; font.pixelSize: 18; text: card.p.title }
                            Small { x: 40; y: 40; width: card.width - 56; color: card.p.state === "broken" ? Theme.signal : Theme.quiet
                                text: card.p.state === "on" && !card.busy && card.load ? (card.load.cpu === null ? "" : (card.load.cpu * 100).toFixed(card.load.cpu < 0.1 ? 1 : 0) + "%, ") + S.Servers.size(card.load.mem) + ", port " + (card.p.ports.map(o => o.port).join(" and ") || "none") : S.Servers.state(card.p) }
                            History { visible: card.p.runs; x: 16; y: 68; width: card.width - 32 - tools.width - 12; height: 30; count: Math.max(1, Math.round(width / 6)); values: S.Servers.bars(card.p.id) }
                            Row {
                                id: tools
                                anchors { right: parent.right; rightMargin: 14 } y: 66; spacing: 6
                                Press { visible: card.p.runs; height: 34; width: 60; size: 13; base: Theme.line; text: "Shell"; onPressed: S.Servers.shell(card.p) }
                                Press { visible: card.p.runs && cards.across > 1; height: 34; width: 36; base: Theme.line; icon: "stop"; danger: true; enabled: card.busy === ""; onPressed: S.Servers.act("stop", card.p.id) }
                                Press { visible: !card.p.runs && cards.across > 1; height: 34; width: 90; size: 13; base: Theme.line; text: "Start"; enabled: card.busy === ""; onPressed: S.Servers.act("start", card.p.id) }
                            }
                        }
                    }
                }
                // ---- A local server
                Rectangle {
                    visible: root.kind === "local"; y: 90; width: about.width; height: 112; color: Theme.tile
                    readonly property var load: root.kind === "local" ? S.Servers.load[root.it?.id ?? ""] : undefined
                    Small { x: 16; y: 14; width: 530; text: "Folder  " + (root.it?.folder ?? "") }
                    Small { x: 16; y: 36; width: 530; text: "Command  " + (root.it?.command ?? "") }
                    History { x: 16; y: 66; width: 380; height: 30; count: 63; values: root.kind === "local" ? S.Servers.bars(root.it?.id ?? "") : [] }
                    Label { anchors { right: parent.right; rightMargin: 16 } y: 74; font.pixelSize: 14; text: parent.load ? ((parent.load.cpu ?? 0) * 100).toFixed(1) + "%, " + S.Servers.size(parent.load.mem) : "" }
                }
                // ---- A system service
                Label { id: note; visible: root.kind === "unit"; y: 90; width: 540; role: "text"; wrapMode: Text.WordWrap; lineHeight: 1.3; color: Theme.quiet
                    text: "It belongs to the system, so a terminal opens and asks for your password." + (root.it?.boot ? " It starts by itself with the computer, also after you turn it off here." : "") }
                // ---- Old containers
                Flickable {
                    visible: root.kind === "unused"; y: 82; width: about.width + 3; height: about.height - y; contentHeight: old.height; clip: true; interactive: contentHeight > height; boundsBehavior: Flickable.StopAtBounds
                    Column {
                        id: old
                        width: about.width; spacing: 6
                        Repeater {
                            model: root.kind === "unused" ? root.it.length : 0
                            Rectangle {
                                id: aged
                                required property int index
                                readonly property var p: root.kind === "unused" ? root.it[index] ?? null : null
                                width: about.width; height: 52; color: Theme.tile
                                Label { x: 16; y: 8; width: 420; role: "display"; font.pixelSize: 16; text: aged.p?.title ?? "" }
                                Small { x: 16; y: 30; width: 420; color: S.Servers.failed[aged.p?.id ?? ""] ? Theme.signal : Theme.quiet; text: aged.p ? S.Servers.failed[aged.p.id] ?? S.Servers.state(aged.p) + (aged.p.image ? ", " + aged.p.image : "") : "" }
                                Press { anchors { right: parent.right; rightMargin: 9; verticalCenter: parent.verticalCenter } width: 76; size: 13; base: Theme.line; text: "Start"; enabled: !S.Servers.busy[aged.p?.id ?? ""]; onPressed: S.Servers.act("start", aged.p.id) }
                            }
                        }
                    }
                }
            }
        }
    }
    // ---- What the picked one writes
    Component {
        id: log
        Item {
            id: box
            implicitHeight: 220
            Label { y: 8; role: "display"; font.pixelSize: 17; width: box.width - 220; text: root.pieces.length > 1 ? "Log of " + (root.part?.title ?? "") : "Log" }
            Row {
                anchors.right: parent.right; spacing: 6; visible: S.Servers.log.length > 0
                Press { id: copying; property bool copied: false; height: 32; width: 76; size: 13; text: copied ? "Copied" : "Copy"; onPressed: { S.Servers.copy(S.Servers.log.map(l => l[0] + " " + l[1]).join("\n")); copied = true; fresh.restart(); } Timer { id: fresh; interval: 1500; onTriggered: copying.copied = false } }
                Press { visible: root.kind === "group"; height: 32; width: 130; size: 13; text: "Open in Kitty"; onPressed: S.Servers.fullLog(root.part) }
            }
            Rectangle {
                y: 42; width: box.width; height: box.height - y; color: root.plan.boxes.log?.col === 0 ? Theme.panel : Theme.ink
                Label { x: 16; y: 14; width: parent.width - 32; visible: S.Servers.log.length === 0; role: "text"; wrapMode: Text.WordWrap; font.pixelSize: 14; color: Theme.quiet
                    text: root.kind === "local" && !root.it?.log ? "This one writes to the terminal it was started in." : "Nothing in the log" }
                ListView {
                    id: pages
                    anchors { fill: parent; margins: 12; leftMargin: 16 } clip: true; spacing: 6; boundsBehavior: Flickable.StopAtBounds
                    // Stays at the end, unless you scrolled up to read.
                    property bool end: true
                    onMovementEnded: end = atYEnd
                    onCountChanged: if (end) Qt.callLater(positionViewAtEnd)
                    Connections { target: S.Servers; function onLogOfChanged() { pages.end = true; } }
                    model: S.Servers.lines
                    delegate: Item {
                        required property string clock
                        required property string said
                        required property bool bad
                        width: pages.width; height: words.height
                        Small { text: parent.clock }
                        Label { id: words; x: parent.clock ? 74 : 0; width: parent.width - x; wrapMode: Text.WrapAnywhere; maximumLineCount: 4; font.pixelSize: 13; color: parent.bad ? Theme.signal : Theme.bone; text: parent.said || " " }
                    }
                    WheelHandler { acceptedDevices: PointerDevice.AllDevices; onWheel: event => { const most = Math.max(pages.originY, pages.originY + pages.contentHeight - pages.height); pages.contentY = Math.max(pages.originY, Math.min(most, pages.contentY - (event.pixelDelta.y || event.angleDelta.y * 0.6))); pages.end = pages.contentY >= most - 2; } }
                }
            }
        }
    }
}
