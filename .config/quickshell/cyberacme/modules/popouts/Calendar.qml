import QtQuick
import Quickshell
import qs.theme
import qs.config
import qs.components
import qs.services as S

// The date, a month and a timer. With Calinator, also what is on each day, and room to add more.
Item {
    id: root
    readonly property color line: Theme.bone
    readonly property int wide: 636     // of the part that is always there
    readonly property var agenda: S.Agenda
    property string picked: ""
    function pick(name) {
        if (name === picked) return;
        const d = agenda.dayOf(name);
        side.from = Qt.vector2d(0, name > picked ? 1 : -1); picked = name; open = "";
        if (d.getMonth() !== month || d.getFullYear() !== year) { year = d.getFullYear(); month = d.getMonth(); agenda.need(d); grid.again(); }
        side.again();
    }
    property string open: ""           // the event whose details show
    Component.onCompleted: { agenda.freshen(); picked = agenda.picked || agenda.today; if (agenda.picked) { const d = agenda.dayOf(picked); year = d.getFullYear(); month = d.getMonth(); agenda.need(d); } }
    Component.onDestruction: agenda.picked = ""
    // Opened on another day while it is up.
    Connections { target: S.Agenda; function onPickedChanged() { if (S.Agenda.picked) root.pick(S.Agenda.picked); } }
    SystemClock { id: clock; precision: SystemClock.Seconds }
    readonly property date today: clock.date
    property int year: today.getFullYear()
    property int month: today.getMonth()
    // Weeks start on Monday. A week belongs to the year of its Thursday.
    readonly property date first: { const d = new Date(year, month, 1); return new Date(year, month, 1 - (d.getDay() + 6) % 7); }
    readonly property int rows: Math.ceil(((new Date(year, month, 1).getDay() + 6) % 7 + new Date(year, month + 1, 0).getDate()) / 7)
    implicitHeight: 252 + rows * 46 + 18 + 96 + 52
    function week(d) {
        const t = new Date(d.getFullYear(), d.getMonth(), d.getDate() - (d.getDay() + 6) % 7 + 3), start = new Date(t.getFullYear(), 0, 4);
        return 1 + Math.round(((t - start) / 86400000 - 3 + (start.getDay() + 6) % 7) / 7);
    }
    function turn(by) { const d = new Date(year, month + by, 1); year = d.getFullYear(); month = d.getMonth(); agenda.need(d); grid.again(); }
    readonly property int length: Math.round((new Date(today.getFullYear() + 1, 0, 1) - new Date(today.getFullYear(), 0, 1)) / 86400000)
    readonly property int day: Math.round((new Date(today.getFullYear(), today.getMonth(), today.getDate()) - new Date(today.getFullYear(), 0, 1)) / 86400000) + 1

    Label { x: 20; y: 8; role: "display"; font.pixelSize: 112; text: root.today.getDate() }
    Label { x: 262; y: 28; width: 350; role: "display"; font.pixelSize: 30; text: Qt.formatDate(root.today, "dddd") }
    Label { x: 263; y: 66; font.pixelSize: 17; text: Qt.formatDate(root.today, "MMMM yyyy") }
    Label { x: 263; y: 96; width: 350; font.pixelSize: 14; color: Theme.quiet; text: "Week " + root.week(root.today) + ". " + (root.day === root.length ? "Last day of the year." : (root.length - root.day) + " days (" + ((root.length - root.day) / root.length * 100).toFixed(1) + "%) left this year.") }
    // The year so far.
    Row {
        x: 25; y: 140; spacing: 3
        Repeater {
            model: 73
            Rectangle {
                required property int index
                readonly property int here: Math.ceil(root.day / root.length * 73) - 1
                width: 5; height: 14; color: index === here ? Theme.acid : index < here ? Theme.bone : Theme.dim
            }
        }
    }
    Label { x: 25; y: 182; role: "display"; font.pixelSize: 19; text: Qt.formatDate(new Date(root.year, root.month, 1), root.year === root.today.getFullYear() ? "MMMM" : "MMMM yyyy") }
    Row {
        x: root.wide - 24 - width; y: 175; spacing: 6
        Press { text: "Today"; enabled: root.month !== root.today.getMonth() || root.year !== root.today.getFullYear() || root.picked !== root.agenda.today; onPressed: { if (root.month !== root.today.getMonth() || root.year !== root.today.getFullYear()) { root.year = root.today.getFullYear(); root.month = root.today.getMonth(); grid.again(); } root.pick(root.agenda.today); } }
        Press { width: 34; icon: "chevron-left"; onPressed: root.turn(-1) }
        Press { width: 34; icon: "chevron-right"; onPressed: root.turn(1) }
    }
    Repeater {
        model: ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
        Label { required property int index; required property string modelData; x: 76 + index * 77; y: 222; width: 73; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 14; text: modelData; color: Theme.quiet }
    }
    Build {
        id: grid
        x: 24; y: 248; width: 590; height: root.rows * 46; from: Qt.vector2d(0, -1)
        Repeater {
            model: root.rows
            Label { required property int index; y: index * 46; width: 34; height: 42; verticalAlignment: Text.AlignVCenter; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 14; color: Theme.quiet
                text: root.week(new Date(root.first.getFullYear(), root.first.getMonth(), root.first.getDate() + index * 7)) }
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
                readonly property bool chosen: root.agenda.present && name === root.picked
                x: 52 + index % 7 * 77; y: Math.floor(index / 7) * 46; width: 73; height: 42
                color: now ? Theme.acid : over.containsMouse ? Theme.dim : inside ? Theme.tile : "transparent"
                border { width: chosen ? 3 : 0; color: now ? Theme.bone : Theme.acid }
                Label { anchors { centerIn: parent; verticalCenterOffset: cell.list.length > 0 ? -4 : 0 } role: cell.inside ? "display" : "mono"; font.pixelSize: 17; text: cell.day.getDate()
                    color: cell.now ? Theme.ink : !cell.inside ? Theme.dim : cell.index % 7 > 4 ? Theme.quiet : Theme.bone }
                // One block for each event, up to four.
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter; y: 31; spacing: 3; opacity: cell.inside ? 1 : 0.4
                    Repeater { model: cell.list.slice(0, 4); Rectangle { required property var modelData; width: 9; height: 4; color: cell.now ? Theme.ink : root.agenda.colour(modelData) } }
                }
                MouseArea { id: over; anchors.fill: parent; enabled: root.agenda.present; hoverEnabled: enabled; cursorShape: Qt.PointingHandCursor; onClicked: root.pick(cell.name) }
            }
        }
    }
    Rectangle {
        x: 3; y: 252 + root.rows * 46 + 14; width: root.wide - 6; height: 96; color: Theme.panel
        Label { x: 22; y: 16; role: "display"; font.pixelSize: 18; text: S.Focus.active ? S.Focus.title : "Timer" }
        Label { x: 22; y: 44; width: 190; font.pixelSize: 14; lineHeight: 1.15; wrapMode: Text.WordWrap; color: S.Focus.running ? Theme.acid : S.Focus.paused ? Theme.bone : Theme.quiet; text: S.Focus.active ? S.Focus.text + (S.Focus.paused ? ", paused" : " left") : "Shows on the clock while it runs" }
        Row {
            anchors { right: parent.right; rightMargin: 21; verticalCenter: parent.verticalCenter } spacing: 8
            Repeater {
                model: [5, 15, 25, 60]
                Press { required property int modelData; width: S.Focus.active ? 62 : 90; height: 46; text: modelData === 60 ? "1 hour" : modelData + " min"; size: S.Focus.active ? 13 : 14; selected: S.Focus.active && S.Focus.minutes === modelData; onPressed: S.Focus.start(modelData) }
            }
            Press { visible: S.Focus.active; width: 44; height: 46; icon: S.Focus.running ? "pause" : "play"; onPressed: S.Focus.toggle() }
            Press { visible: S.Focus.active; width: 58; height: 46; text: "Stop"; danger: true; size: 13; onPressed: S.Focus.reset() }
        }
    }
    Label { x: 25; anchors { bottom: parent.bottom; bottomMargin: 18 } font.pixelSize: 14; text: Qt.formatDateTime(root.today, "t") + " time zone"; color: Theme.quiet }
    Label { x: root.wide - 24 - width; anchors { bottom: parent.bottom; bottomMargin: 18 } text: Qt.formatTime(root.today, "HH:mm:ss") }

    // ---- What is on that day
    Rectangle {
        visible: root.agenda.present
        x: root.wide; y: 0; width: root.width - x - 3; height: root.height - 3; color: Theme.panel
        readonly property var list: root.agenda.on(root.picked)
        id: page
        Build {
            id: side
            anchors { fill: parent; bottomMargin: 118 } from: Qt.vector2d(0, 1); enter: 260
            Label { x: 24; y: 24; width: 280; role: "display"; font.pixelSize: 40; minimumPixelSize: 24; fontSizeMode: Text.HorizontalFit; text: root.agenda.dayName(root.picked) }
            Label { x: 25; y: 74; font.pixelSize: 14; color: Theme.quiet; text: Qt.formatDate(root.agenda.dayOf(root.picked), "d MMMM yyyy") + (page.list.length > 0 ? ", " + page.list.length + (page.list.length === 1 ? " event" : " events") : "") }
            // Nothing on: what comes after it, a click away.
            Column {
                visible: page.list.length === 0
                x: 24; y: 122; width: parent.width - 48; spacing: 10
                readonly property var next: root.agenda.events.find(e => e.first > root.picked) ?? null
                Label { role: "display"; font.pixelSize: 19; text: "Nothing planned" }
                Press {
                    visible: parent.next !== null; width: parent.width; height: 66; bare: true; onPressed: root.pick(parent.next.first)
                    Label { x: 16; y: 13; width: parent.width - 32; font { bold: true; pixelSize: 15 } text: "Next: " + (parent.parent.parent.next?.title ?? ""); color: parent.parent.front }
                    Label { x: 16; y: 37; font.pixelSize: 13; text: parent.parent.parent.next ? root.agenda.when(parent.parent.parent.next) : ""; color: parent.parent.soft }
                }
            }
            ListView {
                id: listing
                x: 24; y: 112; width: parent.width - 48; height: parent.height - y; clip: true; spacing: 6; boundsBehavior: Flickable.StopAtBounds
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
            x: 24; y: parent.height - 106; width: parent.width - 48; height: 48; color: Theme.bone
            border { width: 3; color: words.activeFocus ? Theme.acid : Theme.bone }
            Glyph { x: 14; anchors.verticalCenter: parent.verticalCenter; width: 20; height: 20; name: "add"; color: Theme.ink }
            Label { x: 46; anchors.verticalCenter: parent.verticalCenter; visible: words.text === ""; font.pixelSize: 14; text: root.picked === root.agenda.today ? "Lunch tomorrow 1pm" : "Lunch 1pm, on this day"; color: Theme.dim }
            TextInput {
                id: words
                anchors { fill: parent; leftMargin: 46; rightMargin: 14 }
                verticalAlignment: TextInput.AlignVCenter; clip: true; maximumLength: 200; activeFocusOnTab: true; selectByMouse: true
                font { family: Theme.mono; pixelSize: 15; bold: true } color: Theme.ink; selectionColor: Theme.acid; selectedTextColor: Theme.ink
                // Without a day of its own, it goes on the one you are looking at.
                readonly property bool dated: /\b(today|tonight|tomorrow|tmrw?|mon|tues?|wed|thu(rs?)?|fri|sat|sun|(mon|tues|wednes|thurs|fri|satur|sun)day|next|every|in \d+|jan|feb|mar|apr|may|june?|july?|aug|sept?|oct|nov|dec|(janu|febru)ary|march|april|august|(sept|nov|dec)ember|october)\b|\d+[\/.-]\d+|\d{4}-\d\d/i.test(text)
                onTextEdited: root.agenda.trouble = ""
                onAccepted: if (text.trim() !== "") root.agenda.add(text + (dated || root.picked === root.agenda.today ? "" : " " + root.picked))
                Connections { target: S.Agenda; function onAdded(event) { words.text = ""; if (event?.start) root.pick(event.all_day ? event.start : S.Agenda.key(new Date(event.start))); } }
            }
        }
        Label {
            x: 24; y: parent.height - 42; width: parent.width - 170; font.pixelSize: 13
            readonly property string wrong: root.agenda.trouble
            text: wrong || (root.agenda.place ? "Goes to " + root.agenda.place.name : ""); color: wrong ? Theme.signal : place.containsMouse && root.agenda.places.length > 1 ? Theme.acid : Theme.quiet
            MouseArea { id: place; anchors { fill: parent; margins: -6 } enabled: root.agenda.places.length > 1; hoverEnabled: enabled; cursorShape: Qt.PointingHandCursor; onClicked: root.agenda.nextPlace() }
        }
        Press { anchors { right: parent.right; rightMargin: 24 } y: parent.height - 50; height: 30; size: 13; text: "Open Calinator"; onPressed: { root.agenda.app(); S.Popouts.close(); } }
    }
    Label { visible: root.agenda.present; x: 176; anchors { bottom: parent.bottom; bottomMargin: 18 } width: 238; font.pixelSize: 14; color: root.agenda.problem && !root.agenda.syncing ? Theme.signal : Theme.quiet; text: root.agenda.state }
    Press { visible: root.agenda.present && root.agenda.online; x: 424; anchors { bottom: parent.bottom; bottomMargin: 11 } width: 92; height: 30; size: 13; text: "Sync now"; enabled: !root.agenda.syncing; onPressed: root.agenda.sync() }
}
