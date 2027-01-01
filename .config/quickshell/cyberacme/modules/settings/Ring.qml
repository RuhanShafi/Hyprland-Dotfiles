import QtQuick
import qs.theme
import qs.components
import qs.services as S

// The blades either side of an open page: four a side, whatever the number of pages. The rest wait round the back.
// `at` is the open page, counted on without end. Between two whole numbers, the blade between those pages is on its
// way across the screen and all the others move up one place.
Item {
    id: root
    property real at: 0
    property real amount: 1
    readonly property int count: S.Settings.pages.length
    readonly property int reach: Math.min(4, Math.floor((count - 1) / 2))
    readonly property int base: Math.floor(at + 0.0001)
    readonly property real t: Math.max(0, at - base)
    readonly property bool still: t < 0.001
    readonly property int lean: 54
    readonly property int high: 96
    readonly property int low: 574
    // By place, counted from the page outwards. The last one is off the screen.
    readonly property var inner: [0, 202, 118, 62, 24, -60] // its edge nearest the page, from the edge of the screen
    readonly property var wide: [0, 84, 56, 38, 24, 24]
    readonly property var sizes: [0, 48, 34, 23, 14, 10]
    readonly property var digits: [0, 32, 24, 18, 13, 10]
    readonly property var tones: [0, 0, 1, 2, 3, 3].map(i => [Theme.bone, Theme.mix(Theme.accent, Theme.ink, 0.12), Theme.mix(Theme.accent, Theme.ink, 0.5), Theme.mix(Theme.accent, Theme.ink, 0.76)][i])
    readonly property real side: inner[1]
    // Where the crossing blade is: its left edge.
    readonly property real across: width - side + (2 * side - wide[1] - width) * t
    readonly property real travel: width - 2 * side + wide[1]
    property int hot: -1               // the page whose blade is pointed at
    onBaseChanged: hot = -1
    function name(n) { return ((n % count) + count) % count; }
    function between(list, p) { const i = Math.min(4, Math.floor(p)), f = p - i; return list[i] + (list[i + 1] - list[i]) * f; }
    function fit(size, text) { return Math.min(size, (low - high - 2 * lean) / text.length / 0.72); }

    component Words: Title {
        property real turn: -90
        rotation: turn; width: implicitWidth; height: implicitHeight
    }
    // The ones at the sides.
    component Blade: Build {
        id: blade
        property bool before: true
        property int far: 1            // place while nothing moves
        readonly property int n: root.name(before ? root.base - far : root.base + 1 + far)
        readonly property real place: Math.max(1, before ? far + root.t : far + 1 - root.t)
        readonly property int near: Math.max(1, Math.round(place))
        readonly property real edge: root.between(root.inner, place)
        readonly property real w: root.between(root.wide, place)
        readonly property int i: Math.min(4, Math.floor(place))
        readonly property color tone: root.hot === n && root.still ? Theme.acid : Theme.mix(root.tones[i], root.tones[i + 1], place - i)
        readonly property color front: Theme.on(tone)
        readonly property string text: S.Settings.pages[n].name
        // Those further out lie on top, and each reaches to the edge of the screen.
        z: place
        x: before ? -60 : root.width - width + 60; width: 60 + Math.max(0, root.inner[1]) + root.lean; height: root.height
        visible: amount > 0 && edge + root.lean > 0
        still: true; seed: 0.13 * far + (before ? 0.4 : 0); cell: 9; from: Qt.vector2d(0, 1)
        // It starts next to the page and runs outwards.
        amount: root.amount >= 1 ? 1 : Math.max(0, Math.min(1, root.amount * 1.3 - place * 0.07))
        function put(v) { return before ? v + 60 : width - v - 60; }
        Plate {
            anchors.fill: parent; color: blade.tone; line: 3
            readonly property real l: root.lean
            points: [[-58, -4], [blade.edge, -4], [blade.edge, root.high], [blade.edge + l, root.high + l], [blade.edge + l, root.low - l], [blade.edge, root.low], [blade.edge, height + 4], [-58, height + 4]].map(p => Qt.point(blade.put(p[0]), p[1]))
        }
        Words {
            // The last one has no neighbour to follow, so its name sits in the middle of all of it.
            readonly property real out: Math.max(0, 1 - Math.abs(blade.place - 4))
            readonly property real mid: blade.edge - blade.w / 2 + root.lean - out * 27
            turn: blade.before ? -90 : 90
            x: blade.put(mid) - width / 2; y: (root.high + root.low) / 2 - height / 2; color: blade.front; text: blade.text
            font.pixelSize: root.fit(root.sizes[blade.near], text); scale: root.between(root.sizes, blade.place) / root.sizes[blade.near]
        }
        Title { x: blade.put(blade.edge - blade.w / 2) - width / 2; y: root.height - 30 - height / 2; color: blade.front; text: blade.n + 1; font.pixelSize: root.digits[blade.near]; scale: root.between(root.digits, blade.place) / root.digits[blade.near] }
    }
    // The one between two pages. It bulges to the left from the right side, and to the right once it is over.
    Build {
        id: cross
        readonly property real l: root.lean * (2 * root.t - 1)
        readonly property int ahead: root.name(root.base + 1)
        readonly property int behind: root.name(root.base)
        readonly property color tone: root.hot === ahead && root.still ? Theme.acid : Theme.bone
        readonly property real w: root.wide[1]
        x: root.across - root.lean; width: w + 2 * root.lean; height: root.height; z: 0.5
        still: true; seed: 0.13; cell: 9; from: Qt.vector2d(0, 1); amount: root.amount >= 1 ? 1 : Math.max(0, Math.min(1, root.amount * 1.3 - 0.07))
        Plate {
            anchors.fill: parent; color: cross.tone; line: 3
            readonly property real a: root.lean
            readonly property real b: root.lean + cross.w
            readonly property real d: root.lean
            readonly property real l: cross.l
            points: [Qt.point(a, -4), Qt.point(b, -4), Qt.point(b, root.high), Qt.point(b + l, root.high + d), Qt.point(b + l, root.low - d), Qt.point(b, root.low), Qt.point(b, height + 4), Qt.point(a, height + 4), Qt.point(a, root.low), Qt.point(a + l, root.low - d), Qt.point(a + l, root.high + d), Qt.point(a, root.high)]
        }
        // Its name breaks up on the way, and becomes that of the page it leaves behind.
        component Changing: Build {
            id: change
            property string text
            property real turn: 90
            x: root.lean + cross.w / 2 + cross.l - width / 2; y: root.high; width: cross.w; height: root.low - root.high; still: true; cell: 6; seed: 0.5; from: Qt.vector2d(0, turn > 0 ? -1 : 1)
            Words { anchors.centerIn: parent; turn: change.turn; text: change.text; color: Theme.ink; font.pixelSize: root.fit(48, text) }
        }
        Changing { text: S.Settings.pages[cross.ahead].name; turn: 90; amount: Math.max(0, 1 - root.t * 2) }
        Changing { text: S.Settings.pages[cross.behind].name; turn: -90; amount: Math.max(0, root.t * 2 - 1) }
        Title { x: root.lean + cross.w / 2 - width / 2; y: root.height - 30 - height / 2; font.pixelSize: 32; color: Theme.ink; text: (root.t < 0.5 ? cross.ahead : cross.behind) + 1 }
    }
    Repeater { model: root.reach; Blade { required property int index; far: index + 1 } }
    // While still, the last of these waits just off the screen and the crossing one stands in for the first.
    Repeater { model: root.reach; Blade { required property int index; before: false; far: index + 1 } }

    // The blades lie over each other, so this works out which one is meant.
    component Side: MouseArea {
        id: area
        property bool before: true
        property real gather: 0
        function find(mouse) {
            const y = mouse.y, bulge = Math.max(0, Math.min(root.lean, y - root.high, root.low - y)), u = (before ? mouse.x : width - mouse.x) - bulge;
            if (u >= root.side) return 0;
            let far = 1;
            while (far < root.reach && u < root.inner[far + 1]) far++;
            return before ? -far : far;
        }
        function page(mouse) { const by = find(mouse); return by === 0 ? -1 : root.name(root.base + by); }
        z: 20; x: before ? 0 : root.width - width; width: root.side + root.lean; height: root.height; enabled: root.still
        hoverEnabled: true; cursorShape: root.hot >= 0 ? Qt.PointingHandCursor : Qt.ArrowCursor
        onPositionChanged: mouse => root.hot = page(mouse)
        onExited: root.hot = -1
        onClicked: mouse => { const n = page(mouse); if (n >= 0) S.Settings.show(n); }
        onWheel: wheel => { const d = wheel.angleDelta.y || wheel.angleDelta.x; gather += d; if (Math.abs(gather) >= 120) { S.Settings.turn(gather > 0 ? -1 : 1); gather = 0; } }
    }
    Side {}
    Side { before: false }
}
