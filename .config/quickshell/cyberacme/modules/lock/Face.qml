import QtQuick
import QtQuick.Shapes
import Quickshell
import qs.config
import qs.theme
import qs.components
import qs.services

// Everything on the lock screen but its picture: the frame, the time and the readings. Standby shows the same,
// so this asks `from` (services/Lock.qml or services/Standby.qml) and never the Lock service itself.
Item {
    id: root
    property string output: ""
    required property var from
    property string which: "lock"      // or "standby": whose arrangement
    property Component gate            // the password, or the buttons Standby has there
    property Component cards           // Standby's notifications
    property bool arranging: false     // in the settings menu: what has nothing to show says so
    property var held: null            // the piece being moved there
    property real scaled: 1
    readonly property alias places: spread
    readonly property alias slot: slot
    property string sign: "CyberAcme Systems"
    SystemClock { id: clock; precision: SystemClock.Minutes }
    readonly property string hours: Qt.formatDateTime(clock.date, "HH")
    readonly property string minutes: Qt.formatDateTime(clock.date, "mm")
    // Always in English, like the rest of the shell.
    readonly property var days: ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
    readonly property var months: ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]

    readonly property bool song: Config.lock.music && Media.present
    readonly property bool full: !Pieces.options(which, "media").hide
    readonly property bool keys: which === "standby" && !arranging // on the lock screen, every key is for the password
    readonly property bool planned: glance.today.length > 0 || glance.next !== null
    Places {
        id: spread
        anchors.fill: parent
        which: root.which; output: root.output; spots: root.from.spots; scaled: root.scaled; held: root.held
        picture: root.from.picture; grid: root.from.picture?.grid ?? null
        sizes: ({ events: [308, root.planned ? plans.height + 17 : 40], sign: [signed.implicitWidth + 136, 16] })
        // What is playing is shown once: the controls say it too.
        missing: [root.full || !(root.song || root.arranging) ? "song" : ""].concat(root.arranging ? [] : [root.song ? "" : "media", root.planned ? "" : "events", root.from.switches.length > 0 ? "" : "switches"])
    }
    component Part: Piece { places: spread; picked: root.from.accent }
    Frame { id: frame; anchors.fill: parent; places: spread }
    // Something came or went by itself, so the frame rebuilds around what is left.
    readonly property string absent: String(spread.missing.filter(id => id !== "song"))
    onAbsentChanged: frame.again()

    // Time
    Part {
        id: ruler
        part: "ruler"
        Repeater {
            model: 61
            Rectangle {
                required property int index
                readonly property int now: parseInt(root.minutes)
                x: index * 10; width: 4; height: index % 15 === 0 ? 30 : index % 5 === 0 ? 21 : 13
                color: index === now ? Theme.acid : ruler.front; opacity: index <= now ? 1 : 0.35
            }
        }
    }
    // Today, and the first thing after it
    readonly property var glance: Agenda.glance
    component Plans: Column {
        id: list
        property var by                // the piece it is in, for its colours
        visible: root.planned
        width: 308; spacing: 10
        Repeater {
            model: root.glance.today
            Item {
                id: plan
                required property var modelData
                readonly property bool over: Agenda.over(modelData)
                readonly property bool live: Agenda.live(modelData)
                width: 308; height: 20
                Rectangle { y: 1; width: 5; height: 17; color: plan.live ? Theme.acid : plan.over ? list.by.faint : Agenda.colour(plan.modelData) }
                Label { x: 14; anchors.verticalCenter: parent.verticalCenter; font { bold: true; pixelSize: 15 } color: plan.over ? list.by.soft : list.by.front; text: plan.modelData.allDay ? "All day" : Agenda.time(plan.modelData.start) }
                Label { x: 86; width: 222; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 15; color: plan.over ? list.by.soft : list.by.front
                    text: Agenda.named ? plan.modelData.title : plan.modelData.allDay ? "Event" : "to " + Agenda.time(plan.modelData.end) }
            }
        }
        Label { visible: root.glance.more > 0; x: 86; font.pixelSize: 13; color: list.by.soft; text: "and " + root.glance.more + " more" }
        Rectangle { visible: root.glance.today.length > 0 && root.glance.next !== null; width: 308; height: 2; color: list.by.faint }
        Item {
            visible: root.glance.next !== null
            width: 308; height: name.visible ? 42 : 18
            Label { font.pixelSize: 13; width: 308; color: Agenda.named ? list.by.soft : list.by.front; text: root.glance.next ? "Next, " + Agenda.when(root.glance.next).replace(/^Tomorrow/, "tomorrow") : "" }
            Label { id: name; visible: Agenda.named; y: 21; width: 308; color: list.by.front; font { bold: true; pixelSize: 15 } text: root.glance.next?.title ?? "" }
        }
    }
    Part { id: hour; part: "hour"; stretch: false; Number { k: hour.k; ending: hour.turned; value: root.hours; look: hour.look; light: hour.front } }
    Part { id: minute; part: "minute"; stretch: false; Number { k: minute.k; ending: minute.turned; value: root.minutes; look: minute.look; light: minute.front } }

    Part { id: date; part: "date"; Label { width: 308; role: "display"; color: date.front; font.pixelSize: 23; font.capitalization: Font.AllUppercase; text: root.days[clock.date.getDay()] + " " + clock.date.getDate() + " " + root.months[clock.date.getMonth()] } }
    Part { id: weather; part: "weather"; Label { width: 308; color: weather.front; font.pixelSize: 17; text: Weather.city + (Weather.fresh ? " " + Weather.degrees + "\u00b0" : "") } }
    Part {
        id: battery
        part: "battery"
        Label { anchors.verticalCenter: parent.verticalCenter; text: Power.charging ? "Charging" : "Battery"; color: battery.soft }
        SegmentBar { x: 86; y: 2; width: 165; count: 14; value: Power.level; color: Power.critical ? Theme.signal : battery.front; empty: battery.faint }
        Label { anchors { right: parent.right; verticalCenter: parent.verticalCenter } color: battery.front; font.pixelSize: 17; text: Power.percent + "%" }
    }
    Part {
        id: events
        part: "events"
        Rectangle { visible: events.plate; width: 308; height: 2; color: events.faint }
        Plans { id: plans; y: 17; by: events }
        Label { visible: root.arranging && !root.planned; y: 14; color: events.soft; text: "No events coming up" }
    }

    // Work done this year
    Part {
        id: work
        part: "work"
        readonly property var recent: root.from.days.slice(-371)
        readonly property int weeks: Math.max(1, Math.ceil(recent.length / 7))
        readonly property bool usual: plate && !dark && r?.colour !== "picture"
        function shade(n) { const i = n === 0 ? 0 : n < 3 ? 1 : n < 6 ? 2 : n < 10 ? 3 : 4; return usual ? ["#23272B", "#6B7378", "#9CA3A4", "#C6CAC7", Theme.bone][i] : Theme.mix(front, behind, [0.85, 0.55, 0.35, 0.15, 0][i]); }
        readonly property int day: Math.round((new Date(clock.date.getFullYear(), clock.date.getMonth(), clock.date.getDate()) - new Date(clock.date.getFullYear(), 0, 1)) / 86400000) + 1
        Label { role: "display"; color: work.front; font.pixelSize: 16; font.capitalization: Font.AllUppercase; text: "Day " + work.day + " of " + (new Date(clock.date.getFullYear(), 1, 29).getMonth() === 1 ? 366 : 365) }
        Label {
            anchors.right: parent.right; color: work.soft; visible: work.recent.length > 0
            text: root.from.days.reduce((a, b) => a + b, 0) + " contributions, " + root.from.days.filter(n => n > 0).length + " active days"
        }
        Repeater {
            model: work.recent
            Rectangle {
                required property int index
                required property int modelData
                x: Math.round(Math.floor(index / 7) * work.width / work.weeks); y: 28 + index % 7 * 14; width: 8; height: 10
                color: index === work.recent.length - 1 ? Theme.acid : work.shade(modelData)
            }
        }
    }

    // Who it is, or that it is not locked
    Part {
        id: titled
        part: "sign"
        Label { id: signed; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 13; color: titled.soft; text: root.sign }
        Glyph { x: signed.implicitWidth + 16; width: 120; height: 16; name: "barcode"; color: titled.soft }
    }
    Part {
        id: played
        part: "song"
        Item {
        anchors.fill: parent
        Block {
            width: 44; height: 44; topRight: 8; color: Theme.tile
            Glyph { anchors.centerIn: parent; width: 20; height: 20; name: "music"; visible: !art.ready }
            Picture { id: art; anchors.fill: parent; source: root.from.cover; detail: Qt.size(200, 200); cell: 3; live: 0.08; effect: root.from.effects && Media.coverEffect; opacity: Media.playing ? 1 : 0.45 }
            // The cut corner, over the cover
            Shape { visible: played.plate && !played.dark; x: 36; width: 8; height: 8; ShapePath { fillColor: Theme.ink; strokeWidth: -1; PathPolyline { path: [Qt.point(0, 0), Qt.point(8, 0), Qt.point(8, 8), Qt.point(0, 0)] } } }
        }
        Label { x: 56; y: 1; width: parent.width - 56 - 196; font.bold: true; color: played.front; text: Media.title || "Nothing playing" }
        Label { x: 56; y: 25; width: parent.width - 56 - 120; font.pixelSize: 13; color: played.soft; text: Media.artist + (Media.present && !Media.playing ? " (paused)" : "") }
        Item {
            visible: Media.present
            anchors.right: parent.right; width: 176; height: 44
            Rectangle { y: 10; width: 176; height: 4; color: played.faint; visible: Media.length > 0 }
            Rectangle { y: 10; width: Math.round(176 * Media.progress); height: 4; color: root.from.music }
            Label { anchors.right: parent.right; y: 25; font.pixelSize: 13; color: played.soft; text: Media.time(Media.position) + (Media.length > 0 ? " / " + Media.time(Media.length) : "") }
        }
    }
    }

    // What the bar has: its menu and bell, and the readings between them
    Part { part: "menu"; id: menu; Block { anchors.fill: parent; topRight: 12; bottomRight: 12; flipX: menu.turned; color: Theme.bone; Glyph { anchors.centerIn: parent; width: 34; height: 34; name: "logo"; color: Theme.ink } } }
    Part {
        id: readings
        part: "readings"
        Column {
            anchors.verticalCenter: parent.verticalCenter; width: 48; spacing: 12
            component Reading: Column {
                property alias icon: icon.name
                property alias text: words.text
                width: 48; spacing: 3
                Glyph { id: icon; anchors.horizontalCenter: parent.horizontalCenter; width: 20; height: 20; color: readings.front }
                Label { id: words; anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: 12; color: readings.soft }
            }
            Reading { icon: Audio.muted ? "volume-muted" : "volume"; text: Audio.muted || !Audio.ready ? "off" : Audio.percent }
            Reading { icon: Network.isWired ? "ethernet" : Network.online ? "wifi" : "wifi-off"; text: Network.isWired ? "lan" : Network.online ? Network.signal : "off" }
            Reading { icon: "bluetooth"; text: BluetoothInfo.on ? BluetoothInfo.connected.length : "off" }
        }
    }
    Part {
        id: bell
        part: "bell"
        readonly property string count: Config.lock.notices ? root.from.notices : "0"
        readonly property bool waiting: count !== "0"
        readonly property color ring: waiting ? root.from.accent : Theme.tile
        Block { anchors.fill: parent; topRight: 12; bottomRight: 12; flipX: bell.turned; color: bell.ring }
        Glyph { x: 24 - width / 2; y: bell.waiting ? 8 : 17; width: bell.waiting ? 18 : 20; height: width; name: "bell"; color: Theme.on(bell.ring) }
        Label { visible: bell.waiting; y: 27; width: 48; horizontalAlignment: Text.AlignHCenter; text: bell.count; font { bold: true; pixelSize: 15 } color: Theme.on(bell.ring) }
    }

    // What you can use
    Part { id: media; part: "media"; Player { anchors.fill: parent; by: media; from: root.from; keys: root.keys } }
    Part { id: stats; part: "stats"; Loader { active: stats.visible; sourceComponent: Readings { by: stats; from: root.from } } }
    Part { id: timer; part: "timer"; FocusTimer { anchors.fill: parent; by: timer; from: root.from; keys: root.keys } }
    Part { id: switches; part: "switches"; Flips { by: switches; from: root.from; keys: root.keys } }

    Part { part: "cards"; Loader { anchors.fill: parent; active: root.cards !== null; sourceComponent: root.cards } }
    Part {
        id: slot
        part: "gate"
        readonly property real end: x + (gateway.item?.end ?? 0) * k // where the last character is, on the screen
        Loader { id: gateway; anchors.fill: parent; sourceComponent: root.gate }
    }
}
