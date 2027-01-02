import QtQuick
import Quickshell
import Quickshell.Io
import qs.theme
import qs.config
import qs.components
import qs.services as S

// The date, a month and a timer. With Calinator, also what is on each day, and room to add more.
Sections {
    id: root
    name: "calendar"
    line: Theme.bone
    parts: ({ date: date, month: page, timer: timer, sync: sync, agenda: planned, clock: big, next: next, places: places, weather: weather, notes: notes })
    lacks: agenda.present ? [] : ["agenda", "next"]
    readonly property var agenda: S.Agenda
    property string day: ""            // the day you are looking at
    property bool forward: true
    signal turned()                    // another month
    signal chosen()                    // another day
    function pick(name) {
        if (name === day) return;
        const d = agenda.dayOf(name);
        forward = name > day; day = name; open = "";
        if (d.getMonth() !== month || d.getFullYear() !== year) { year = d.getFullYear(); month = d.getMonth(); agenda.need(d); turned(); }
        chosen();
    }
    property string open: ""           // the event whose details show
    Component.onCompleted: { agenda.freshen(); day = agenda.picked || agenda.today; if (agenda.picked) { const d = agenda.dayOf(day); year = d.getFullYear(); month = d.getMonth(); agenda.need(d); } }
    Component.onDestruction: agenda.picked = ""
    // Opened on another day while it is up.
    Connections { target: S.Agenda; function onPickedChanged() { if (S.Agenda.picked) root.pick(S.Agenda.picked); } }
    SystemClock { id: clock; precision: SystemClock.Seconds }
    readonly property date today: clock.date
    property int year: today.getFullYear()
    property int month: today.getMonth()
    // A week belongs to the year of its Thursday.
    readonly property int start: S.Menus.get("calendar", "month", "start")   // 1 Monday, 0 Sunday
    readonly property date first: { const d = new Date(year, month, 1); return new Date(year, month, 1 - (d.getDay() + 7 - start) % 7); }
    readonly property int rows: Math.ceil(((new Date(year, month, 1).getDay() + 7 - start) % 7 + new Date(year, month + 1, 0).getDate()) / 7)
    function week(d) {
        const t = new Date(d.getFullYear(), d.getMonth(), d.getDate() - (d.getDay() + 6) % 7 + 3), january = new Date(t.getFullYear(), 0, 4);
        return 1 + Math.round(((t - january) / 86400000 - 3 + (january.getDay() + 6) % 7) / 7);
    }
    function turn(by) { const d = new Date(year, month + by, 1); year = d.getFullYear(); month = d.getMonth(); agenda.need(d); turned(); }
    readonly property int length: Math.round((new Date(today.getFullYear() + 1, 0, 1) - new Date(today.getFullYear(), 0, 1)) / 86400000)
    readonly property int nth: Math.round((new Date(today.getFullYear(), today.getMonth(), today.getDate()) - new Date(today.getFullYear(), 0, 1)) / 86400000) + 1

    Component {
        id: date
        Item {
            id: box
            readonly property bool slim: width < 540
            readonly property int many: Math.floor((width + 3) / 8)
            readonly property real tx: slim ? 0 : 239
            readonly property real ty: slim ? 118 : 20
            readonly property real ry: slim ? left.y + left.height + 14 : 132
            implicitHeight: ry + 14
            Label { x: -4; role: "display"; font.pixelSize: 112; text: root.today.getDate() }
            Label { x: box.tx - 1; y: box.ty; width: box.width - x; role: "display"; font.pixelSize: 30; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 16; text: Qt.formatDate(root.today, "dddd") }
            Label { x: box.tx; y: box.ty + 38; font.pixelSize: 17; text: Qt.formatDate(root.today, "MMMM yyyy") }
            Label { id: left; x: box.tx; y: box.ty + 68; width: box.width - x; font.pixelSize: 14; wrapMode: Text.WordWrap; color: Theme.quiet; text: "Week " + root.week(root.today) + ". " + (root.nth === root.length ? "Last day of the year." : (root.length - root.nth) + " days (" + ((root.length - root.nth) / root.length * 100).toFixed(1) + "%) left this year.") }
            // The year so far.
            Row {
                y: box.ry; spacing: 3
                Repeater {
                    model: box.many
                    Rectangle {
                        required property int index
                        readonly property int here: Math.ceil(root.nth / root.length * box.many) - 1
                        width: 5; height: 14; color: index === here ? Theme.acid : index < here ? Theme.bone : Theme.dim
                    }
                }
            }
        }
    }
    Component {
        id: page
        Item {
            id: box
            readonly property bool weeks: S.Menus.get("calendar", "month", "weeks") && width > 330
            readonly property real lead: weeks ? (width > 480 ? 52 : 40) : 0
            readonly property real each: (width - lead + 4) / 7
            implicitHeight: 73 + root.rows * 46 - 4
            Connections { target: root; function onTurned() { grid.again(); } }
            Label { y: 7; width: box.width - 156; role: "display"; font.pixelSize: 19; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 12; text: Qt.formatDate(new Date(root.year, root.month, 1), root.year === root.today.getFullYear() ? "MMMM" : "MMMM yyyy") }
            Row {
                anchors.right: parent.right; spacing: 6
                Press { text: "Today"; enabled: root.month !== root.today.getMonth() || root.year !== root.today.getFullYear() || root.day !== root.agenda.today; onPressed: { if (root.month !== root.today.getMonth() || root.year !== root.today.getFullYear()) { root.year = root.today.getFullYear(); root.month = root.today.getMonth(); root.turned(); } root.pick(root.agenda.today); } }
                Press { width: 34; icon: "chevron-left"; onPressed: root.turn(-1) }
                Press { width: 34; icon: "chevron-right"; onPressed: root.turn(1) }
            }
            Repeater {
                model: 7
                Label { required property int index; x: box.lead + index * box.each; y: 47; width: box.each - 4; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 14; text: ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"][(index + root.start) % 7]; color: Theme.quiet }
            }
            Build {
                id: grid
                y: 73; width: parent.width; height: root.rows * 46; from: Qt.vector2d(0, -1)
                Repeater {
                    model: root.rows
                    Label { required property int index; y: index * 46; visible: box.weeks; width: 34; height: 42; verticalAlignment: Text.AlignVCenter; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 14; color: Theme.quiet
                        text: root.week(new Date(root.first.getFullYear(), root.first.getMonth(), root.first.getDate() + index * 7 + (root.start === 0 ? 1 : 0))) }
                }
                Repeater {
                    model: root.rows * 7
                    Rectangle {
                        id: cell
                        required property int index
                        readonly property date day: new Date(root.first.getFullYear(), root.first.getMonth(), root.first.getDate() + index)
                        readonly property bool inside: day.getMonth() === root.month
                        readonly property bool now: day.toDateString() === root.today.toDateString()
                        readonly property string name: root.agenda.key(day)
                        readonly property var list: root.agenda.on(name)
                        readonly property bool chosen: root.agenda.present && name === root.day
                        x: box.lead + Math.round(index % 7 * box.each); y: Math.floor(index / 7) * 46; width: Math.round(box.each) - 4; height: 42
                        color: now ? Theme.acid : over.containsMouse ? Theme.dim : inside ? Theme.tile : "transparent"
                        border { width: chosen ? 3 : 0; color: now ? Theme.bone : Theme.acid }
                        Label { anchors { centerIn: parent; verticalCenterOffset: cell.list.length > 0 ? -4 : 0 } role: cell.inside ? "display" : "mono"; font.pixelSize: 17; text: cell.day.getDate()
                            color: cell.now ? Theme.ink : !cell.inside ? Theme.dim : [0, 6].includes(cell.day.getDay()) ? Theme.quiet : Theme.bone }
                        // One block for each event, up to four.
                        Row {
                            anchors.horizontalCenter: parent.horizontalCenter; y: 31; spacing: 3; opacity: cell.inside ? 1 : 0.4
                            Repeater { model: cell.list.slice(0, 4); Rectangle { required property var modelData; width: box.each > 60 ? 9 : 6; height: 4; color: cell.now ? Theme.ink : root.agenda.colour(modelData) } }
                        }
                        MouseArea { id: over; anchors.fill: parent; enabled: root.agenda.present; hoverEnabled: enabled; cursorShape: Qt.PointingHandCursor; onClicked: root.pick(cell.name) }
                    }
                }
            }
        }
    }
    Component {
        id: timer
        Item {
            id: box
            readonly property bool slim: width < 560
            implicitHeight: slim ? keys.y + keys.height : 64
            Label { y: 0; width: box.slim ? box.width : 190; role: "display"; font.pixelSize: 18; text: S.Focus.active ? S.Focus.title : "Timer" }
            Label { id: says; y: 28; width: box.slim ? box.width : 190; font.pixelSize: 14; lineHeight: 1.15; wrapMode: Text.WordWrap; color: S.Focus.running ? Theme.acid : S.Focus.paused ? Theme.bone : Theme.quiet; text: S.Focus.active ? S.Focus.text + (S.Focus.paused ? ", paused" : " left") : "Shows on the clock while it runs" }
            Grid {
                id: keys
                x: box.slim ? 0 : box.width - width; y: box.slim ? says.y + says.height + 14 : 9; spacing: 8; columns: box.slim ? (S.Focus.active ? (box.width > 200 ? 3 : 2) : box.width > 330 ? 4 : 2) : 6
                readonly property real one: box.slim ? (box.width - 8 * (columns - 1)) / columns : 0
                Repeater {
                    model: [5, 15, 25, 60]
                    Press { required property int modelData; width: keys.one || (S.Focus.active ? 62 : 90); height: 46; text: modelData === 60 ? "1 hour" : modelData + " min"; size: S.Focus.active ? 13 : 14; selected: S.Focus.active && S.Focus.minutes === modelData; onPressed: S.Focus.start(modelData) }
                }
                Press { visible: S.Focus.active; width: keys.one || 44; height: 46; icon: S.Focus.running ? "pause" : "play"; onPressed: S.Focus.toggle() }
                Press { visible: S.Focus.active; width: keys.one || 58; height: 46; text: "Stop"; danger: true; size: 13; onPressed: S.Focus.reset() }
            }
        }
    }
    Component {
        id: sync
        Item {
            id: box
            readonly property bool slim: width < 520
            implicitHeight: slim ? (button.visible ? 84 : state.text && state.visible ? 50 : 22) : 30
            Label { y: box.slim ? 2 : 5; width: box.slim ? box.width - 80 : implicitWidth; font.pixelSize: 14; text: Qt.formatDateTime(root.today, "t") + (box.width > 230 ? " time zone" : ""); color: Theme.quiet }
            Label { anchors.right: parent.right; y: box.slim ? 0 : 3; text: Qt.formatTime(root.today, "HH:mm:ss") }
            Label { id: state; visible: root.agenda.present; x: box.slim ? 0 : 152; y: box.slim ? 26 : 5; width: box.slim ? box.width : 238; font.pixelSize: 14; color: root.agenda.problem && !root.agenda.syncing ? Theme.signal : Theme.quiet; text: root.agenda.state }
            Press { id: button; visible: root.agenda.present && root.agenda.online; x: box.slim ? 0 : 400; y: box.slim ? 52 : 0; width: 92; height: 30; size: 13; text: "Sync now"; enabled: !root.agenda.syncing; onPressed: root.agenda.sync() }
        }
    }
    // ---- What is on that day
    Component {
        id: planned
        Item {
            readonly property var list: root.agenda.on(root.day)
            id: page
            implicitHeight: 420
            Build {
                id: side
                Connections { target: root; function onChosen() { side.from = Qt.vector2d(0, root.forward ? 1 : -1); side.again(); } }
                anchors { fill: parent; bottomMargin: 98 } from: Qt.vector2d(0, 1); enter: 260
                Label { width: parent.width - 60; role: "display"; font.pixelSize: 40; minimumPixelSize: 24; fontSizeMode: Text.HorizontalFit; text: root.agenda.dayName(root.day) }
                Label { y: 50; width: parent.width; font.pixelSize: 14; color: Theme.quiet; text: Qt.formatDate(root.agenda.dayOf(root.day), "d MMMM yyyy") + (page.list.length > 0 ? ", " + page.list.length + (page.list.length === 1 ? " event" : " events") : "") }
                // Nothing on: what comes after it, a click away.
                Column {
                    visible: page.list.length === 0
                    y: 98; width: parent.width; spacing: 10
                    readonly property var next: root.agenda.events.find(e => e.first > root.day) ?? null
                    Label { role: "display"; font.pixelSize: 19; text: "Nothing planned" }
                    Press {
                        visible: parent.next !== null; width: parent.width; height: 66; bare: true; onPressed: root.pick(parent.next.first)
                        Label { x: 16; y: 13; width: parent.width - 32; font { bold: true; pixelSize: 15 } text: "Next: " + (parent.parent.parent.next?.title ?? ""); color: parent.parent.front }
                        Label { x: 16; y: 37; font.pixelSize: 13; text: parent.parent.parent.next ? root.agenda.when(parent.parent.parent.next) : ""; color: parent.parent.soft }
                    }
                }
                ListView {
                    id: listing
                    y: 88; width: parent.width; height: parent.height - y; clip: true; spacing: 6; boundsBehavior: Flickable.StopAtBounds
                    model: page.list
                    delegate: Rectangle {
                        id: row
                        required property var modelData
                        readonly property bool on: root.open === modelData.key
                        readonly property bool live: root.agenda.live(modelData)
                        readonly property bool past: root.agenda.over(modelData) && !on
                        readonly property color front: on ? Theme.ink : past ? Theme.quiet : Theme.bone
                        readonly property color soft: on ? Theme.ink : Theme.quiet
                        width: listing.width; height: on ? details.y + details.height + 16 : 66
                        color: on ? Theme.acid : over.containsMouse ? Theme.dim : Theme.tile
                        Behavior on height { enabled: Config.motion.enabled; NumberAnimation { duration: Theme.enter; easing.type: Easing.OutCubic } }
                        clip: true
                        MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.open = row.on ? "" : row.modelData.key }
                        Rectangle { width: 6; height: parent.height; color: row.on ? Theme.ink : row.live ? Theme.acid : root.agenda.colour(row.modelData) }
                        Label { x: 20; y: row.modelData.allDay ? 24 : 13; role: "display"; font.pixelSize: row.modelData.allDay ? 15 : 19; text: row.modelData.allDay ? "All day" : root.agenda.time(row.modelData.start); color: row.front }
                        Label { x: 20; y: 39; visible: !row.modelData.allDay; font.pixelSize: 13; text: "to " + root.agenda.time(row.modelData.end); color: row.soft }
                        Label { id: title; x: 104; y: 13; width: parent.width - 118; font { bold: true; pixelSize: 15 } wrapMode: row.on ? Text.Wrap : Text.NoWrap; maximumLineCount: row.on ? 3 : 1; text: row.modelData.title; color: row.front }
                        Label { id: more; x: 104; y: title.y + title.height + 5; width: title.width; font.pixelSize: 13; text: row.live ? "Now, " + root.agenda.away(Math.max(1, Math.ceil((row.modelData.end - root.today.getTime()) / 60000))) + " left" : row.modelData.place || row.modelData.calendar; color: row.live && !row.on ? Theme.acid : row.soft }
                        Column {
                            id: details
                            visible: row.on
                            x: 20; y: more.y + more.height + 14; width: parent.width - 34; spacing: 12
                            Label { visible: row.modelData.place !== "" && row.live; width: parent.width; wrapMode: Text.Wrap; maximumLineCount: 2; font.pixelSize: 13; text: row.modelData.place; color: Theme.ink }
                            Label { visible: text !== ""; width: parent.width; wrapMode: Text.Wrap; maximumLineCount: 5; role: "text"; font.pixelSize: 15; text: S.Notifications.clean(row.modelData.notes, 600); color: Theme.ink }
                            Label { font.pixelSize: 13; width: parent.width; text: row.modelData.calendar + (row.modelData.repeats ? ", repeats" : "") + (row.modelData.last > row.modelData.first ? ", until " + root.agenda.short(row.modelData.last) : ""); color: Theme.ink }
                            Row {
                                spacing: 6
                                Press { visible: row.modelData.video !== ""; text: "Join call"; base: Theme.ink; onPressed: { root.agenda.join(row.modelData); S.Popouts.close(); } }
                                Press { text: "Copy"; base: Theme.ink; onPressed: root.agenda.copy(row.modelData) }
                            }
                        }
                    }
                }
            }
            // ---- A new one, in plain words
            Rectangle {
                y: parent.height - 86; width: parent.width; height: 48; color: Theme.bone
                border { width: 3; color: words.activeFocus ? Theme.acid : Theme.bone }
                Glyph { x: 14; anchors.verticalCenter: parent.verticalCenter; width: 20; height: 20; name: "add"; color: Theme.ink }
                Label { x: 46; anchors.verticalCenter: parent.verticalCenter; visible: words.text === ""; font.pixelSize: 14; text: root.day === root.agenda.today ? "Lunch tomorrow 1pm" : "Lunch 1pm, on this day"; color: Theme.dim }
                TextInput {
                    id: words
                    anchors { fill: parent; leftMargin: 46; rightMargin: 14 }
                    verticalAlignment: TextInput.AlignVCenter; clip: true; maximumLength: 200; activeFocusOnTab: true; selectByMouse: true
                    font { family: Theme.mono; pixelSize: 15; bold: true } color: Theme.ink; selectionColor: Theme.acid; selectedTextColor: Theme.ink
                    // Without a day of its own, it goes on the one you are looking at.
                    readonly property bool dated: /\b(today|tonight|tomorrow|tmrw?|mon|tues?|wed|thu(rs?)?|fri|sat|sun|(mon|tues|wednes|thurs|fri|satur|sun)day|next|every|in \d+|jan|feb|mar|apr|may|june?|july?|aug|sept?|oct|nov|dec|(janu|febru)ary|march|april|august|(sept|nov|dec)ember|october)\b|\d+[\/.-]\d+|\d{4}-\d\d/i.test(text)
                    onTextEdited: root.agenda.trouble = ""
                    onAccepted: if (text.trim() !== "") root.agenda.add(text + (dated || root.day === root.agenda.today ? "" : " " + root.day))
                    Connections { target: S.Agenda; function onAdded(event) { words.text = ""; if (event?.start) root.pick(event.all_day ? event.start : S.Agenda.key(new Date(event.start))); } }
                }
            }
            Label {
                y: parent.height - 22; width: parent.width - 150; font.pixelSize: 13
                readonly property string wrong: root.agenda.trouble
                text: wrong || (root.agenda.place ? "Goes to " + root.agenda.place.name : ""); color: wrong ? Theme.signal : place.containsMouse && root.agenda.places.length > 1 ? Theme.acid : Theme.quiet
                MouseArea { id: place; anchors { fill: parent; margins: -6 } enabled: root.agenda.places.length > 1; hoverEnabled: enabled; cursorShape: Qt.PointingHandCursor; onClicked: root.agenda.nextPlace() }
            }
            Press { anchors.right: parent.right; y: parent.height - 30; height: 30; size: 13; text: "Open Calinator"; onPressed: { root.agenda.app(); S.Popouts.close(); } }
        }
    }

    // ---- Put away until you want them
    Component {
        id: big
        Item {
            id: box
            implicitHeight: time.contentHeight + 30
            Label { id: time; x: -2; width: box.width; role: "display"; font.pixelSize: 84; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 30; text: S.Widgets.time(root.today) }
            Label { y: time.contentHeight + 8; width: box.width; font.pixelSize: 14; color: Theme.quiet; text: Qt.formatDate(root.today, box.width > 260 ? "dddd d MMMM yyyy" : "ddd d MMMM") }
        }
    }
    Component {
        id: next
        Item {
            id: box
            readonly property var list: root.agenda.upcoming.slice(0, 4)
            implicitHeight: 30 + (list.length === 0 ? 20 : rows.height)
            Label { role: "display"; font.pixelSize: 18; text: "Next events" }
            Label { y: 32; visible: box.list.length === 0; font.pixelSize: 14; color: Theme.quiet; text: "Nothing planned" }
            Column {
                id: rows
                y: 30; width: box.width; spacing: 6
                Repeater {
                    model: box.list.length
                    Press {
                        id: line
                        required property int index
                        readonly property var e: box.list[index] ?? null
                        readonly property bool slim: width < 330
                        width: box.width; height: slim ? 50 : 36; bare: true; onPressed: root.pick(e.first)
                        Rectangle { width: 6; height: parent.height; color: line.e ? root.agenda.live(line.e) ? Theme.acid : root.agenda.colour(line.e) : Theme.dim }
                        Label { x: 16; y: line.slim ? 28 : 10; width: line.slim ? line.width - 24 : 140; font.pixelSize: 13; color: line.soft; text: line.e ? root.agenda.when(line.e) : "" }
                        Label { x: line.slim ? 16 : 160; y: line.slim ? 8 : 9; width: line.width - x - 10; font { bold: true; pixelSize: 14 } color: line.front; text: line.e?.title ?? "" }
                    }
                }
            }
        }
    }
    Component {
        id: places
        Item {
            id: box
            readonly property var names: S.Menus.get("calendar", "places", "places").split(",").map(p => p.trim()).filter(p => p).slice(0, 6)
            readonly property int across: width > 500 ? 3 : width > 300 ? 2 : 1
            // Minutes ahead of UTC for each, or null for one it does not know.
            property var ahead: []
            readonly property string asked: JSON.stringify([names, root.today.getHours()])
            onAskedChanged: soon.restart()
            Component.onCompleted: soon.restart()
            Timer { id: soon; interval: 50; onTriggered: { look.running = false; look.command = ["sh", "-c", 's=$1; shift; for p; do echo "$(sh "$s" "$p")"; done', "-", Quickshell.shellPath("scripts/zone.sh"), ...box.names]; look.running = true; } }
            Process {
                id: look
                stdout: StdioCollector { onStreamFinished: box.ahead = text.split("\n").map(l => { const m = l.match(/^\S+ ([+-])(\d\d)(\d\d)$/); return m ? (m[1] === "-" ? -1 : 1) * (m[2] * 60 + +m[3]) : null; }) }
            }
            implicitHeight: 32 + (names.length === 0 ? 20 : grid.height)
            Label { role: "display"; font.pixelSize: 18; text: "Other places" }
            Label { y: 34; visible: box.names.length === 0; font.pixelSize: 14; color: Theme.quiet; text: "No places chosen" }
            Grid {
                id: grid
                y: 32; columns: box.across; columnSpacing: 12; rowSpacing: 12
                Repeater {
                    model: box.names.length
                    Item {
                        id: one
                        required property int index
                        readonly property var minutes: box.ahead[index] ?? null
                        readonly property date there: new Date(root.today.getTime() + ((minutes ?? 0) + root.today.getTimezoneOffset()) * 60000)
                        readonly property int days: minutes === null ? 0 : Math.round((new Date(there.getFullYear(), there.getMonth(), there.getDate()) - new Date(root.today.getFullYear(), root.today.getMonth(), root.today.getDate())) / 86400000)
                        width: (box.width - 12 * (box.across - 1)) / box.across; height: 50
                        Label { width: parent.width; role: "display"; font.pixelSize: 26; text: one.minutes === null ? "-" : S.Widgets.time(one.there) }
                        Label { y: 32; width: parent.width; font.pixelSize: 13; color: Theme.quiet; text: box.names[one.index] + (one.minutes === null && box.ahead.length > 0 ? ", no such city" : one.days > 0 ? ", tomorrow" : one.days < 0 ? ", yesterday" : "") }
                    }
                }
            }
        }
    }
    Component {
        id: weather
        Item {
            id: box
            readonly property var today: S.Weather.fresh ? S.Weather.data.weather[0] : null
            readonly property bool slim: width < 330
            implicitHeight: today === null ? 52 : slim ? 102 : 58
            Label { visible: box.today === null; role: "display"; font.pixelSize: 18; text: "Weather today" }
            Label { y: 32; visible: box.today === null; font.pixelSize: 14; color: Theme.quiet; text: "No forecast yet" }
            Glyph { visible: box.today !== null; y: 8; width: 40; height: 40; name: S.Weather.icon; color: Theme.accent }
            Label { visible: box.today !== null; x: 56; role: "display"; font.pixelSize: 46; text: S.Weather.degrees + "°" }
            Label { visible: box.today !== null; x: box.slim ? 0 : 160; y: box.slim ? 62 : 8; width: box.width - x; font { bold: true; pixelSize: 15 } text: S.Weather.words }
            Label { visible: box.today !== null; x: box.slim ? 0 : 160; y: box.slim ? 84 : 32; width: box.width - x; font.pixelSize: 14; color: Theme.quiet; text: box.today ? "High " + box.today.maxtempC + "°, low " + box.today.mintempC + "°" : "" }
        }
    }
    // Yours, in a file beside the settings.
    Component {
        id: notes
        Item {
            id: box
            implicitHeight: 30 + Math.max(110, Math.min(260, words.height + 24))
            Label { role: "display"; font.pixelSize: 18; text: "Notes" }
            Rectangle {
                y: 30; width: box.width; height: box.height - y; color: Theme.tile; border { width: words.activeFocus ? 2 : 0; color: Theme.acid }
                Label { x: 14; y: 12; visible: words.text === "" && !words.activeFocus; font.pixelSize: 14; color: Theme.quiet; text: "Click to write" }
                MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onClicked: words.forceActiveFocus() }
                Flickable {
                    id: sheet
                    anchors { fill: parent; margins: 12 } clip: true; contentHeight: words.height; interactive: contentHeight > height; boundsBehavior: Flickable.StopAtBounds
                    TextEdit {
                        id: words
                        width: sheet.width; wrapMode: TextEdit.Wrap; selectByMouse: true; activeFocusOnTab: true; textFormat: TextEdit.PlainText
                        font { family: Theme.text; pixelSize: 15 } color: Theme.bone; selectionColor: Theme.acid; selectedTextColor: Theme.ink
                        onTextChanged: if (activeFocus) wait.restart()
                        onCursorRectangleChanged: { const c = cursorRectangle; if (c.y < sheet.contentY) sheet.contentY = c.y; else if (c.y + c.height > sheet.contentY + sheet.height) sheet.contentY = c.y + c.height - sheet.height; }
                        // These belong to the text, not to moving between buttons.
                        Keys.onPressed: event => { if ([Qt.Key_Up, Qt.Key_Down, Qt.Key_Left, Qt.Key_Right].includes(event.key)) S.Popouts.keys = false; }
                        Component.onDestruction: if (wait.running) file.setText(text)
                    }
                }
            }
            Timer { id: wait; interval: 500; onTriggered: file.setText(words.text) }
            FileView { id: file; path: Config.folder + "/notes.txt"; blockLoading: true; printErrors: false; onLoaded: if (!words.activeFocus && words.text !== text()) words.text = text() }
        }
    }
}
