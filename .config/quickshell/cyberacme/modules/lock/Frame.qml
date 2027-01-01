import QtQuick
import QtQuick.Shapes
import qs.config
import qs.theme
import qs.components
import qs.services

// The lock screen's frame: thin and even, swelling where something sits in it. The menu and bell are
// where this screen's own bar has them, and the rest turns over when that bar is on the right.
// The settings preview uses it too, so it must not touch the Lock service.
Item {
    id: root
    property string output: ""
    property var places: ({})          // Sides.spots: where the bar drew its menu and bell
    property real scaled: 1            // of those places, when this is not as tall as the screen
    property string count: "0"         // notifications waiting
    property color accent: Theme.accent
    property real dated: 200           // height of what is in the date's corner
    property bool song: false          // room for what is playing
    property bool working: true        // room for the year's work

    readonly property bool far: Sides.of(output, "rail") === "right"
    readonly property real grown: Config.bar.railSize / 48
    readonly property int edge: 24
    readonly property real passAt: Math.max(660, (width - 616) / 2)
    // Places are given from the bar's side.
    function px(x, wide) { return far ? width - x - wide : x; }

    component Poly: Shape {
        id: poly
        property var points: []
        preferredRendererType: Shape.CurveRenderer
        ShapePath { fillColor: Theme.ink; strokeWidth: -1; PathPolyline { path: poly.points.concat([poly.points[0]]).map(p => Qt.point(root.far ? poly.width - p[0] : p[0], p[1])) } }
    }
    Shape {
        anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
        ShapePath {
            fillColor: Theme.ink; strokeWidth: -1; fillRule: ShapePath.OddEvenFill
            PathPolyline { readonly property real w: root.width; readonly property real h: root.height; path: [[0, 0], [w, 0], [w, h], [0, h], [0, 0]].map(p => Qt.point(p[0], p[1])) }
            PathPolyline { readonly property real w: root.width; readonly property real h: root.height; path: [[24, 50], [50, 24], [w - 50, 24], [w - 24, 50], [w - 24, h - 50], [w - 50, h - 24], [50, h - 24], [24, h - 50], [24, 50]].map(p => Qt.point(p[0], p[1])) }
        }
    }
    // The date's corner, the year's work, the password and what is playing
    Poly { x: root.px(root.width - 440, width); width: 440; height: root.dated + 82; points: [[0, 0], [440, 0], [440, height], [88, height], [44, height - 44], [44, 68], [0, 24]] }
    Poly { visible: root.working; x: root.px(0, width); y: root.height - 220; width: 640; height: 220; points: [[0, 0], [600, 0], [640, 40], [640, 220], [0, 220]] }
    Poly {
        readonly property real start: root.working ? 624 : root.passAt - 128
        x: root.px(start, width); y: root.height - 108; width: root.passAt + 616 + 112 - start; height: 108
        points: [[0, root.working ? 0 : 84], [root.working ? 0 : 84, 0], [width - 84, 0], [width, 84], [width, 108], [0, 108]]
    }
    Build {
        x: root.px(root.passAt + 660, width); y: root.height - 68; width: root.width - root.passAt - 660; height: 68
        shown: root.song; from: Qt.vector2d(0, 1); enter: 500; leave: 300
        Rectangle { anchors.fill: parent; color: Theme.ink }
    }

    Item {
        id: rail
        x: root.far ? root.width - width * scale : 0
        width: 48; height: root.height / root.grown; scale: root.grown; transformOrigin: Item.TopLeft
        readonly property var spots: Sides.on(root.output, "rail") ? root.places[root.output] ?? {} : {}
        readonly property real menuAt: (spots.menu?.y ?? 0) * root.scaled / root.grown
        readonly property real bellAt: spots.notifications ? spots.notifications.y * root.scaled / root.grown : height - 54
        // The longest stretch the two leave free, for the readings.
        readonly property var room: {
            const first = Math.min(menuAt, bellAt), last = Math.max(menuAt, bellAt);
            return [[0, first], [first + 54, last], [last + 54, height]].sort((a, b) => b[1] - b[0] - (a[1] - a[0]))[0];
        }
        // The frame grows to hold what is in it, 16 wider than the bar.
        component Swell: Poly {
            property Item holds
            readonly property real thin: root.edge / root.grown
            readonly property real deep: 48 + 16 / root.grown
            readonly property real slope: deep - thin
            width: deep; height: holds.height + 2 * (slope + 10)
            x: root.far ? 48 - width : 0; y: holds.y - slope - 10
            points: [[0, 0], [thin, 0], [deep, slope], [deep, height - slope], [thin, height], [0, height]]
        }
        Swell { holds: menu }
        Swell { holds: bell }
        Swell { holds: readings }

        Block { id: menu; y: rail.menuAt; width: 48; height: 54; topRight: 12; bottomRight: 12; flipX: root.far; color: Theme.bone; Glyph { anchors.centerIn: parent; width: 34; height: 34; name: "logo"; color: Theme.ink } }
        Column {
            id: readings
            y: Math.round(rail.room[0] + (rail.room[1] - rail.room[0]) * 0.42 - height / 2); width: 48; spacing: 12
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
            id: bell
            readonly property bool waiting: root.count !== "0"
            readonly property color front: Theme.on(color)
            y: rail.bellAt; width: 48; height: 54; topRight: 12; bottomRight: 12; flipX: root.far; color: waiting ? root.accent : Theme.tile
            Glyph { x: 24 - width / 2; y: bell.waiting ? 8 : 17; width: bell.waiting ? 18 : 20; height: width; name: "bell"; color: bell.front }
            Label { visible: bell.waiting; y: 27; width: 48; horizontalAlignment: Text.AlignHCenter; text: root.count; font { bold: true; pixelSize: 15 } color: bell.front }
        }
    }
}
