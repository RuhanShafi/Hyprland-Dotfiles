import QtQuick
import qs.config
import qs.theme
import qs.components

// Everything that moves on a lock screen. The desktop falls into a heap, what is inside this builds up
// out of it, and unlocking puts the desktop back together. Config.lock says how much of each.
// The settings menu plays it too, so nothing here may use the Lock service.
Item {
    id: root
    property string phase: "waiting"   // waiting, falling, here, rising
    property bool quick: false         // no desktop to begin with
    property bool wrong: false
    property string source             // the picture
    property bool keep: false
    property color accent: Theme.accent
    property Item still: null          // the desktop as it was, as something a shader can read
    property vector4d bars             // how much of each edge the bars take
    required property Item frame
    property bool song: false          // its plate is there
    default property alias content: build.data
    signal failed()

    readonly property var motion: Config.lockMotion
    readonly property bool effects: motion.enabled
    readonly property bool falls: effects && Config.lock.fall
    readonly property bool rises: effects && Config.lock.rise
    readonly property real pace: Config.lock.pace
    readonly property int away: 1300 * pace
    readonly property int back: (rises ? 640 : 320) * pace
    readonly property bool built: phase === "falling" ? risen : phase === "here"
    property bool risen: false

    function kick(x) { if (effects && Config.lock.jumps > 0) heap.kick(x, 0.8 * Config.lock.jumps / 100, 26); }
    function refuse() { if (effects && Config.lock.shake) { heap.kick(width / 2, 1, 110); tearing.restart(); } }

    Rectangle { anchors.fill: parent; color: Theme.ink }
    Picture {
        anchors.fill: parent
        source: root.source; detail: Qt.size(root.width, root.height); keep: root.keep
        shown: root.built; motion: root.motion
        effect: root.effects; fade: 700
        enter: 1100; leave: 380; cell: 6
        // Busier for a moment after a key.
        live: heap.thrown > 0 ? 0.11 : 0.05
        jolt: root.effects ? tear.level : 0
        light: root.wrong ? Theme.mix(Theme.signal, Theme.ink, 0.25) : Theme.mix(root.accent, Theme.ink, 0.45)
        hot: root.wrong ? Theme.signal : Theme.bone
        onFailed: root.failed()
    }
    Rectangle { anchors.fill: parent; color: Theme.ink; opacity: Config.lock.dim / 100 }
    QtObject { id: tear; property real level: 0 }
    NumberAnimation { id: tearing; target: tear; property: "level"; from: 1; to: 0; duration: 800; easing.type: Easing.InQuad }

    ShaderEffect {
        id: heap
        visible: root.effects && (high > 0 || lift > 0)
        anchors.fill: parent
        // These are for blocks of 6 pixels, and the shader counts in blocks.
        property real pile: 0
        property real thrown: 0
        property real spread: 26
        readonly property vector2d size: Qt.vector2d(width, height)
        readonly property real cell: Config.lock.cell
        readonly property real seed: 0.4
        readonly property real high: pile * Config.lock.heap / 100 * 6 / cell
        readonly property real lift: thrown * 6 / cell
        readonly property real wide: spread * 6 / cell
        property real base: 0          // it settles on the edge of the frame, in pixels
        property real at: 0
        // It lies higher on the plates along the bottom: from, to, and how high.
        readonly property vector4d work: plate(0, 600, 220)
        readonly property vector4d pass: plate(624, root.frame.passAt + 644, 108)
        readonly property vector4d song: plate(root.frame.passAt + 700, root.width, songTall)
        property real songTall: root.song ? 68 : 0
        Behavior on songTall { NumberAnimation { duration: 400 } }
        function plate(from, to, tall) { const x = root.frame.px(from, to - from); return Qt.vector4d(x, x + to - from, tall * base / 24, 0); }
        readonly property real tick: ticker.at
        readonly property color color: root.wrong ? Theme.signal : root.accent
        readonly property color hot: Theme.bone
        readonly property color spark: Theme.acid
        fragmentShader: Qt.resolvedUrl("../../theme/shaders/heap.frag.qsb")
        Timer { id: ticker; property int at: 0; interval: 70; repeat: true; running: heap.thrown > 0; onTriggered: at = (at + 1) % 500 }
        NumberAnimation { id: settling; target: heap; property: "thrown"; to: 0 }
        function kick(where, strength, around) { at = where; spread = around; settling.stop(); thrown = strength; settling.duration = Math.min(800, 525 * strength); settling.start(); }
    }

    Build {
        id: build
        anchors.fill: parent
        shown: root.built; motion: root.motion; from: Qt.vector2d(0, 1); enter: 850; leave: 300; cell: 12
        opacity: root.effects || shown ? 1 : 0
        Behavior on opacity { enabled: !root.effects; NumberAnimation { duration: 200 } }
    }

    ShaderEffect {
        id: desktop
        anchors.fill: parent
        visible: root.still !== null && amount < 1.12
        readonly property Item source: root.still
        readonly property vector2d size: Qt.vector2d(width, height)
        readonly property vector4d bars: root.bars
        readonly property bool whole: root.falls && !root.quick && (root.phase === "waiting" || root.phase === "falling")
        property real amount: whole ? 0 : 1.12
        property real bar: whole ? 0 : 1
        readonly property real floorAt: height - heap.base - heap.high * heap.cell / 2
        readonly property real cell: Config.lock.cell
        readonly property real seed: 0.4
        readonly property color dark: Theme.ink
        readonly property color light: root.accent
        readonly property color hot: Theme.bone
        readonly property color spark: Theme.acid
        fragmentShader: Qt.resolvedUrl("../../theme/shaders/fall.frag.qsb")
    }

    component Wait: PauseAnimation { property int time; duration: time * root.pace }
    component Go: NumberAnimation { property int time; duration: time * root.pace }
    ParallelAnimation {
        id: falling
        Go { target: desktop; property: "amount"; from: root.falls ? 0 : 1.12; to: 1.12; time: 1300 }
        SequentialAnimation { Wait { time: 250 } Go { target: desktop; property: "bar"; from: root.falls ? 0 : 1; to: 1; time: 900 } }
        SequentialAnimation {
            Wait { time: 180 }
            Go { target: heap; property: "pile"; from: 0; to: root.falls ? 34 : 8; time: 650; easing.type: Easing.OutQuad }
            Wait { time: 250 }
            Go { target: heap; property: "pile"; to: 8; time: 800; easing.type: Easing.InOutQuad }
        }
        SequentialAnimation { Wait { time: root.falls ? 850 : 0 } Go { target: heap; property: "base"; from: 0; to: 24; time: 700 } }
        // With nothing to wait for, the lock screen comes at once.
        SequentialAnimation { Wait { time: root.falls ? 520 : 0 } PropertyAction { target: root; property: "risen"; value: true } }
    }
    ParallelAnimation {
        id: rising
        NumberAnimation { target: desktop; property: "amount"; from: 1.12; to: root.rises ? 0 : 1.12; duration: root.back }
        NumberAnimation { target: desktop; property: "bar"; from: 1; to: root.rises ? 0 : 1; duration: root.back }
        Go { target: heap; property: "base"; to: 0; time: 180 }
        SequentialAnimation {
            Go { target: heap; property: "pile"; to: root.rises ? 30 : 8; time: 160 }
            NumberAnimation { target: heap; property: "pile"; to: 0; duration: Math.max(1, root.back - 220 * root.pace) }
        }
    }
    function follow() {
        if (phase === "falling") { rising.stop(); risen = false; falling.restart(); }
        else if (phase === "here") { if (!falling.running) { rising.stop(); heap.pile = 8; heap.base = 24; desktop.amount = 1.12; desktop.bar = 1; } }
        else if (phase === "rising" && effects) { falling.stop(); rising.restart(); }
    }
    onPhaseChanged: follow()
    // A screen that joins late has missed the fall.
    Component.onCompleted: if (phase !== "waiting") { follow(); risen = true; }
}
