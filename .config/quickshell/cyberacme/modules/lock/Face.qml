import QtQuick
import QtQuick.Shapes
import Quickshell
import qs.config
import qs.theme
import qs.components
import qs.services

// Everything on the lock screen but its picture: the frame, the time and the readings.
Item {
    id: root
    property string output: ""
    readonly property alias password: password
    SystemClock { id: clock; precision: SystemClock.Minutes }
    readonly property string hours: Qt.formatDateTime(clock.date, "HH")
    readonly property string minutes: Qt.formatDateTime(clock.date, "mm")
    // Always in English, like the rest of the shell.
    readonly property var days: ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
    readonly property var months: ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]

    readonly property bool song: Config.lock.music && Media.present
    readonly property alias frame: frame
    Frame { id: frame; anchors.fill: parent; output: root.output; places: Lock.spots; accent: Lock.accent; count: Config.lock.notices ? Lock.notices : "0"; dated: dated.height; song: root.song }

    // Time
    Repeater {
        model: 61
        Rectangle {
            required property int index
            readonly property int now: parseInt(root.minutes)
            x: Math.round((root.width - 604) / 2) + index * 10; y: 24; width: 4; height: index % 15 === 0 ? 30 : index % 5 === 0 ? 21 : 13
            color: index === now ? Theme.acid : Theme.bone; opacity: index <= now ? 1 : 0.35
        }
    }
    // Today, and the first thing after it
    readonly property var glance: Agenda.glance
    component Plans: Column {
        visible: root.glance.today.length > 0 || root.glance.next !== null
        width: 308; spacing: 10
        Repeater {
            model: root.glance.today
            Item {
                id: plan
                required property var modelData
                readonly property bool over: Agenda.over(modelData)
                readonly property bool live: Agenda.live(modelData)
                width: 308; height: 20
                Rectangle { y: 1; width: 5; height: 17; color: plan.live ? Theme.acid : plan.over ? Theme.line : Agenda.colour(plan.modelData) }
                Label { x: 14; anchors.verticalCenter: parent.verticalCenter; font { bold: true; pixelSize: 15 } color: plan.over ? Theme.steel : Theme.bone; text: plan.modelData.allDay ? "All day" : Agenda.time(plan.modelData.start) }
                Label { x: 86; width: 222; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 15; color: plan.over ? Theme.steel : Theme.bone
                    text: Agenda.named ? plan.modelData.title : plan.modelData.allDay ? "Event" : "to " + Agenda.time(plan.modelData.end) }
            }
        }
        Label { visible: root.glance.more > 0; x: 86; font.pixelSize: 13; color: Theme.steel; text: "and " + root.glance.more + " more" }
        Rectangle { visible: root.glance.today.length > 0 && root.glance.next !== null; width: 308; height: 2; color: Theme.line }
        Item {
            visible: root.glance.next !== null
            width: 308; height: name.visible ? 42 : 18
            Label { font.pixelSize: 13; width: 308; color: Agenda.named ? Theme.steel : Theme.bone; text: root.glance.next ? "Next, " + Agenda.when(root.glance.next).replace(/^Tomorrow/, "tomorrow") : "" }
            Label { id: name; visible: Agenda.named; y: 21; width: 308; font { bold: true; pixelSize: 15 } text: root.glance.next?.title ?? "" }
        }
    }
    Number { x: frame.px(96, width); y: 46; ending: frame.far; value: root.hours; look: Lock.picture?.hour ?? null }
    Number { x: frame.px(root.width - 620, width); y: root.height - 470; ending: !frame.far; value: root.minutes; look: Lock.picture?.minute ?? null }

    // Date, weather, battery and what is on today. Its corner grows with it.
    Column {
        id: dated
        x: frame.px(root.width - 360, width); y: 46; width: 308; spacing: 15
        Label { role: "display"; font.pixelSize: 23; font.capitalization: Font.AllUppercase; text: root.days[clock.date.getDay()] + " " + clock.date.getDate() + " " + root.months[clock.date.getMonth()] }
        Label { font.pixelSize: 17; text: Weather.city + (Weather.fresh ? " " + Weather.degrees + "\u00b0" : "") }
        Item {
            visible: Power.present
            width: 308; height: 22
            Label { anchors.verticalCenter: parent.verticalCenter; text: Power.charging ? "Charging" : "Battery"; color: Theme.steel }
            SegmentBar { x: 86; y: 2; width: 165; count: 14; value: Power.level; color: Power.critical ? Theme.signal : Theme.bone; empty: Theme.line }
            Label { anchors { right: parent.right; verticalCenter: parent.verticalCenter } font.pixelSize: 17; text: Power.percent + "%" }
        }
        Rectangle { visible: plans.visible; width: 308; height: 2; color: Theme.line }
        Plans { id: plans }
    }

    // Work done this year
    Item {
        id: work
        x: frame.px(92, width); y: root.height - 180; width: 520; height: 126
        readonly property var recent: Lock.days.slice(-371)
        readonly property int weeks: Math.max(1, Math.ceil(recent.length / 7))
        function shade(n) { return n === 0 ? "#23272B" : n < 3 ? "#6B7378" : n < 6 ? "#9CA3A4" : n < 10 ? "#C6CAC7" : Theme.bone; }
        readonly property int day: Math.round((new Date(clock.date.getFullYear(), clock.date.getMonth(), clock.date.getDate()) - new Date(clock.date.getFullYear(), 0, 1)) / 86400000) + 1
        Label { role: "display"; font.pixelSize: 16; font.capitalization: Font.AllUppercase; text: "Day " + work.day + " of " + (new Date(clock.date.getFullYear(), 1, 29).getMonth() === 1 ? 366 : 365) }
        Label {
            anchors.right: parent.right; color: Theme.steel; visible: work.recent.length > 0
            text: Lock.days.reduce((a, b) => a + b, 0) + " contributions, " + Lock.days.filter(n => n > 0).length + " active days"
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

    // Bottom edge
    Label { x: frame.px(92, 520); anchors { verticalCenter: parent.bottom; verticalCenterOffset: -24 } font.pixelSize: 13; color: Theme.steel; text: "CyberAcme Systems" }
    Glyph { x: frame.px(92, 520) + 142; y: root.height - 32; width: 120; height: 16; name: "barcode"; color: Theme.steel }
    Build {
        readonly property real start: frame.passAt + 724
        shown: root.song; from: Qt.vector2d(0, 1); enter: 700; leave: 300
        x: frame.px(start, width); y: root.height - 56; width: root.width - start - 24; height: 44
        Block {
            width: 44; height: 44; topRight: 8; color: Theme.tile
            Glyph { anchors.centerIn: parent; width: 20; height: 20; name: "music"; visible: !art.ready }
            Picture { id: art; anchors.fill: parent; source: Lock.cover; detail: Qt.size(200, 200); cell: 3; live: 0.08; effect: Lock.effects && Media.coverEffect; opacity: Media.playing ? 1 : 0.45 }
            // The cut corner, over the cover
            Shape { x: 36; width: 8; height: 8; ShapePath { fillColor: Theme.ink; strokeWidth: -1; PathPolyline { path: [Qt.point(0, 0), Qt.point(8, 0), Qt.point(8, 8), Qt.point(0, 0)] } } }
        }
        Label { x: 56; y: 1; width: parent.width - 56 - 196; font.bold: true; text: Media.title }
        Label { x: 56; y: 25; width: parent.width - 56 - 120; font.pixelSize: 13; color: Theme.steel; text: Media.artist + (Media.present && !Media.playing ? " (paused)" : "") }
        Item {
            visible: Media.present
            anchors.right: parent.right; width: 176; height: 44
            Rectangle { y: 10; width: 176; height: 4; color: Theme.line; visible: Media.length > 0 }
            Rectangle { y: 10; width: Math.round(176 * Media.progress); height: 4; color: Lock.music }
            Label { anchors.right: parent.right; y: 25; font.pixelSize: 13; color: Theme.steel; text: Media.time(Media.position) + (Media.length > 0 ? " / " + Media.time(Media.length) : "") }
        }
    }

    Password { id: password; x: frame.px(frame.passAt, width); y: root.height - 98; turned: frame.far }
}
