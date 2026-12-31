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
    required property Item wall        // the picture, for the squares along its edge
    readonly property real middle: Math.round((width - 1920) / 2)
    readonly property alias password: password
    SystemClock { id: clock; precision: SystemClock.Minutes }
    readonly property string hours: Qt.formatDateTime(clock.date, "HH")
    readonly property string minutes: Qt.formatDateTime(clock.date, "mm")
    // Always in English, like the rest of the shell.
    readonly property var days: ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
    readonly property var months: ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]

    ShaderEffectSource { id: small; sourceItem: root.wall; textureSize: Qt.size(160, 90); live: true; visible: false; width: 1; height: 1 }
    component Edge: ShaderEffect {
        readonly property ShaderEffectSource source: small
        readonly property vector2d size: Qt.vector2d(width, height)
        property vector4d area
        property real cell: 6
        property real strip: 0
        readonly property color dark: Theme.ink
        readonly property color light: Theme.bone
        fragmentShader: Qt.resolvedUrl("../../theme/shaders/edge.frag.qsb")
    }
    Edge { x: 48; y: 360; width: 240; height: 528; cell: 12; area: Qt.vector4d(48 / root.width, 360 / root.height, 240 / root.width, 528 / root.height) }

    // The frame, with a hole for the picture
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            fillColor: Theme.ink; strokeWidth: -1; fillRule: ShapePath.OddEvenFill
            PathPolyline { readonly property real w: root.width; readonly property real h: root.height; path: [Qt.point(0, 0), Qt.point(w, 0), Qt.point(w, h), Qt.point(0, h), Qt.point(0, 0)] }
            PathPolyline {
                readonly property real w: root.width
                readonly property real h: root.height
                readonly property real m: root.middle
                path: [[48, 48], [72, 24], [m + 1244, 24], [m + 1268, 48], [w - 386, 48], [w - 386, 180], [w - 360, 206], [w - 24, 206],
                    [w - 24, h - 80], [w - 48, h - 56], [m + 1308, h - 56], [m + 1276, h - 24], [m + 700, h - 24], [m + 676, h - 48], [m + 676, h - 168],
                    [m + 648, h - 196], [48, h - 196], [48, 48]].map(p => Qt.point(p[0], p[1]))
            }
        }
    }
    Edge { y: 360; width: 48; height: 240; strip: 1; area: Qt.vector4d(0.47, 0, 0.09, 1) }

    // Time
    Repeater {
        model: 61
        Rectangle {
            required property int index
            readonly property int now: parseInt(root.minutes)
            x: root.middle + 640 + index * 10; y: 24; width: 4; height: index % 15 === 0 ? 30 : index % 5 === 0 ? 21 : 13
            color: index === now ? Theme.acid : Theme.bone; opacity: index <= now ? 1 : 0.35
        }
    }
    Number { x: 80; y: 24; value: root.hours; look: Lock.picture?.hour ?? null }
    Number { anchors { right: parent.right; rightMargin: 28; bottom: parent.bottom; bottomMargin: 84 } ending: true; value: root.minutes; look: Lock.picture?.minute ?? null }

    // Date, weather and battery
    Rectangle { x: root.width - 386; y: 48; width: 10; height: 128; color: Lock.accent }
    Column {
        anchors { right: parent.right; rightMargin: 48; top: parent.top; topMargin: 64 }
        spacing: 16
        Label { anchors.right: parent.right; role: "display"; font.pixelSize: 23; font.capitalization: Font.AllUppercase; text: root.days[clock.date.getDay()] + " " + clock.date.getDate() + " " + root.months[clock.date.getMonth()] }
        Label { anchors.right: parent.right; font.pixelSize: 17; text: Weather.city + (Weather.fresh ? " " + Weather.degrees + "\u00b0" : "") }
        Item {
            visible: Power.present
            anchors.right: parent.right; width: 308; height: 22
            Label { anchors.verticalCenter: parent.verticalCenter; text: Power.charging ? "Charging" : "Battery"; color: Theme.steel }
            SegmentBar { x: 86; y: 2; width: 165; count: 14; value: Power.level; color: Power.critical ? Theme.signal : Theme.bone; empty: Theme.line }
            Label { anchors { right: parent.right; verticalCenter: parent.verticalCenter } font.pixelSize: 17; text: Power.percent + "%" }
        }
    }
    Glyph { x: root.width - 67; y: 229; width: 22; height: 22; name: "cross" }

    // Work done this year
    Item {
        id: work
        x: 80; y: root.height - 182; width: 552; height: 126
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

    // Left bar
    Block { width: 48; height: 48; color: Theme.bone; bottomRight: 14; Glyph { anchors.centerIn: parent; width: 28; height: 28; name: "logo"; color: Theme.ink } }
    Column {
        y: root.height - 380; width: 48; spacing: 12
        component Reading: Column {
            property alias icon: icon.name
            property alias text: words.text
            width: 48; spacing: 3
            Glyph { id: icon; anchors.horizontalCenter: parent.horizontalCenter; width: 20; height: 20 }
            Label { id: words; anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: 12; color: Theme.steel }
        }
        Reading { icon: Audio.muted ? "volume-muted" : "volume"; text: Audio.muted || !Audio.ready ? "off" : Audio.percent }
        Reading { icon: Network.isWired ? "ethernet" : Network.online ? "wifi" : "wifi-off"; text: Network.isWired ? "lan" : Network.online ? Network.signal : "off" }
        Reading { icon: "bluetooth"; text: BluetoothInfo.on ? BluetoothInfo.connected.length : "off" }
    }
    Block {
        y: root.height - 54; width: 48; height: 54; topLeft: 10; color: Lock.accent
        Glyph { x: 9; y: 17; width: 20; height: 20; name: "bell"; color: Theme.ink }
        Label { x: 32; y: 19; text: Lock.notices; font.bold: true; color: Theme.ink }
    }

    // Bottom edge
    Label { x: 64; anchors { verticalCenter: parent.bottom; verticalCenterOffset: -24 } font.pixelSize: 13; color: Theme.steel; text: "CyberAcme Systems" }
    Glyph { x: 206; y: root.height - 32; width: 120; height: 16; name: "barcode"; color: Theme.steel }
    Item {
        x: root.middle + 1320; y: root.height - 50; width: root.width - x - 24; height: 44
        Block {
            width: 44; height: 44; topRight: 8; color: Theme.tile
            Glyph { anchors.centerIn: parent; width: 20; height: 20; name: "music"; visible: !art.ready }
            Picture { id: art; anchors.fill: parent; source: Lock.cover; detail: Qt.size(200, 200); cell: 3; live: 0.08; effect: Lock.effects && Media.coverEffect; opacity: Media.playing ? 1 : 0.45 }
            // The cut corner, over the cover
            Shape { x: 36; width: 8; height: 8; ShapePath { fillColor: Theme.ink; strokeWidth: -1; PathPolyline { path: [Qt.point(0, 0), Qt.point(8, 0), Qt.point(8, 8), Qt.point(0, 0)] } } }
        }
        Label { x: 56; y: 1; width: parent.width - 56 - 196; font.bold: true; text: Media.present ? Media.title : "Nothing playing" }
        Label { x: 56; y: 25; width: parent.width - 56 - 120; font.pixelSize: 13; color: Theme.steel; text: Media.artist + (Media.present && !Media.playing ? " (paused)" : "") }
        Item {
            visible: Media.present
            anchors.right: parent.right; width: 176; height: 44
            Rectangle { y: 10; width: 176; height: 4; color: Theme.line; visible: Media.length > 0 }
            Rectangle { y: 10; width: Math.round(176 * Media.progress); height: 4; color: Lock.music }
            Label { anchors.right: parent.right; y: 25; font.pixelSize: 13; color: Theme.steel; text: Media.time(Media.position) + (Media.length > 0 ? " / " + Media.time(Media.length) : "") }
        }
    }

    Password { id: password; x: root.middle + 692; y: root.height - 112 }
}
