import QtQuick
import qs.theme
import qs.config
import qs.services

// How the shell shows any picture: it builds up from squares of data and never quite settles.
// A new picture builds over the old one. For album covers use Cover, which has a switch.
Item {
    id: root
    property string source
    property size detail               // largest size to load, or all of it
    property bool shown: true
    property bool effect: true         // off for the plain picture
    property bool keep: false          // share it with others that show the same one
    property bool raw: false           // only ever data
    property real cell: Math.max(2, Math.min(6, Math.round(Math.min(width, height) / 80)))
    property real live: 0.16           // share of the blocks that are loose
    property real jolt: 0              // tears it sideways, 0 to 1
    property int fade: 0               // without the effect, how long a new one takes to appear
    property var motion: Config.motion // how everything moves, unless it is for the lock screen
    signal failed()
    property color light: Theme.mix(Theme.accent, Theme.ink, 0.45)
    property color hot: Theme.bone
    property int enter: 700
    property int leave: 320
    readonly property bool ready: front.good
    // Otherwise it builds up and then stands still.
    readonly property bool moving: root.motion.enabled && root.motion.pictures && !(root.motion.saver && Power.present && !Power.plugged)
    clip: true

    property bool useSecond: false
    readonly property Copy front: useSecond ? two : one
    readonly property Copy behind: useSecond ? one : two

    component Copy: Item {
        id: copy
        property string wanted
        property bool good: false
        property real reveal: 0
        readonly property real seed: Math.random()
        anchors.fill: parent
        z: root.front === copy ? 1 : 0
        function load(source) {
            grow.stop(); good = false; reveal = 0;
            image.source = ""; wanted = source; image.source = source; // the same name may hold a new picture
        }
        function go(to) {
            grow.stop();
            if (!root.effect || !root.motion.enabled) { if (root.fade === 0) { reveal = to; if (to === 1) root.behind.load(""); return; } grow.duration = root.fade; }
            else grow.duration = Math.max(1, (to === 1 ? root.enter : root.leave) * root.motion.speed * Math.abs(to - reveal));
            grow.to = to; grow.start();
        }
        NumberAnimation { id: grow; target: copy; property: "reveal"; onFinished: if (copy.reveal === 1 && root.front === copy) root.behind.load("") }
        Image {
            id: image
            anchors.fill: parent
            visible: !root.effect && copy.good && copy.reveal > 0
            opacity: copy.reveal
            asynchronous: true; cache: root.keep; mipmap: true
            fillMode: Image.PreserveAspectCrop; sourceSize: root.detail
            onStatusChanged: if (copy.wanted !== "" && copy.wanted === root.source) {
                if (status === Image.Ready) { copy.good = true; if (root.front !== copy) root.useSecond = !root.useSecond; if (root.shown) copy.go(1); }
                else if (status === Image.Error) { root.front.load(""); root.behind.load(""); root.failed(); }
            }
        }
        ShaderEffect {
            anchors.fill: parent
            visible: root.effect && copy.good && copy.reveal > 0
            readonly property Image source: image
            readonly property vector2d size: Qt.vector2d(width, height)
            readonly property vector2d shape: Qt.vector2d(Math.max(1, image.implicitWidth), Math.max(1, image.implicitHeight))
            readonly property real cell: root.cell * root.motion.cell / 6
            readonly property real reveal: copy.reveal
            readonly property real tick: clock.tick
            readonly property real raw: root.raw ? 1 : 0
            readonly property real live: root.moving ? Math.min(0.6, root.live * root.motion.restless / 100) : 0
            readonly property real seed: copy.seed
            readonly property real jolt: root.motion.enabled ? root.jolt : 0
            readonly property color dark: Theme.ink
            readonly property color light: root.light
            readonly property color hot: root.hot
            fragmentShader: Qt.resolvedUrl("../theme/shaders/data.frag.qsb")
        }
    }
    Copy { id: one }
    Copy { id: two }

    function load() {
        if (source === "") { one.load(""); two.load(""); }
        else if (front.wanted !== source) behind.load(source);
    }
    onSourceChanged: load()
    Component.onCompleted: load()
    onShownChanged: if (ready) front.go(shown ? 1 : 0)
    onEffectChanged: if (ready && shown) { if (effect) front.reveal = 0; front.go(1); }

    // It moves in steps, so it needs no more frames than this.
    Timer {
        id: clock
        property real tick: Math.floor(Math.random() * 1000)
        interval: 70; repeat: true
        running: root.visible && root.effect && root.ready && root.front.reveal > 0 && (root.moving || (root.motion.enabled && root.jolt > 0))
        onTriggered: tick++
    }
}
