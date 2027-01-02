import QtQuick
import qs.theme
import qs.config

// A graphic that breaks apart into the next one whenever it changes. The shell's standard
// transition for symbols; Build does the same for whole panels.
// While `alive` it plays its frames now and then, or, with `scatter`, breaks into squares and back.
Item {
    id: root
    property string name: ""           // a graphic, or
    property string own: ""            // the address of a full-colour picture, shown in shades of `color`
    property color color: Theme.bone
    property bool alive: false
    property bool scatter: false
    property bool arrive: true         // start as squares when it first appears while alive
    property bool present: true        // false breaks it up into nothing, true builds it again
    property bool gone: false          // broken up completely

    readonly property int steps: 14
    property int at: steps
    property int frame: 0
    property bool ready: false
    property var last: null            // what was shown before the latest change
    readonly property var frames: own ? [] : Graphics.frames(name)
    readonly property string now: own || (frames[Math.min(frame, frames.length - 1)]?.url ?? "")
    readonly property bool moving: visible && Config.motion.enabled
    readonly property string shown: own || name
    // The list of graphics may load after this was created.
    onNowChanged: if (ready && !last.url) remember()

    // Kinds: 0 is the picture, 1 the squares, 2 nothing.
    function morph(from, to) {
        effect.kind = Qt.vector2d(from, present ? to : 2);
        effect.seed = Math.random();
        if (!moving) { at = steps; effect.kind = Qt.vector2d(0, present ? 0 : 2); gone = !present; return; }
        at = 0; beat.interval = scatter ? 65 : 38; beat.restart();
    }
    function remember() { last = { url: own || (frames[0]?.url ?? ""), grey: own !== "" }; }
    // Shakes the same picture.
    function shake() { remember(); frame = 0; before.source = last.url; effect.wasGrey = last.grey; morph(0, 0); }

    onShownChanged: {
        if (!ready) return;
        frame = 0;
        if (last) { before.source = last.url; effect.wasGrey = last.grey; }
        morph(effect.kind.y, 0);
        remember();
    }
    onPresentChanged: if (ready) { gone = false; frame = 0; if (!last.url) remember(); before.source = last.url; effect.wasGrey = last.grey; morph(effect.kind.y, 0); }
    onAliveChanged: if (ready) { if (alive) shake(); else { frame = 0; if (at === steps) { beat.stop(); effect.kind = Qt.vector2d(0, present ? 0 : 2); } } }
    onMovingChanged: if (ready) { if (moving && alive) morph(1, 0); else if (!moving) { beat.stop(); frame = 0; at = steps; effect.kind = Qt.vector2d(0, present ? 0 : 2); gone = !present; } }
    Component.onCompleted: {
        remember(); ready = true; gone = !present;
        effect.kind = Qt.vector2d(0, present ? 0 : 2);
        if (alive && arrive) morph(1, 0); else if (alive && moving) { beat.interval = 1200; beat.start(); }
    }

    // A timer, because an animation would redraw the whole bar 60 times a second, even while nothing moves.
    Timer {
        id: beat
        repeat: true
        onTriggered: {
            if (root.at < root.steps) {
                root.at++;
                if (root.at < root.steps) return;
                root.gone = !root.present;
                if (!root.alive || !root.present) return stop();
                interval = root.scatter ? (effect.kind.y === 1 ? 1600 : 4000) : 1200;
            } else if (root.scatter) {
                before.source = root.now;
                root.morph(effect.kind.y, effect.kind.y === 1 ? 0 : 1);
            } else if (root.frames.length > 1) {
                root.frame = (root.frame + 1) % root.frames.length;
                interval = root.frame === 0 ? 2400 : 110;
            } else stop();
        }
    }

    component Picture: Image {
        width: root.width; height: root.height; visible: false
        sourceSize: Qt.size(root.width * 2, root.height * 2); fillMode: Image.PreserveAspectFit; mipmap: true
    }
    Picture { id: before }
    Picture { id: after; source: root.now }
    // Children like any other, so that they let go of the window in time. As mere properties of the effect they outlive it, and
    // the shell crashes when a screen is unplugged while a symbol is hidden.
    component Shot: ShaderEffectSource { width: root.width; height: root.height; visible: false }
    Shot { id: old; sourceItem: before }
    Shot { id: fresh; sourceItem: after }
    ShaderEffect {
        id: effect
        anchors.fill: parent
        property bool wasGrey: false
        readonly property vector2d size: Qt.vector2d(width, height)
        property real amount: root.at / root.steps
        property real seed: 0
        property color color: root.color
        property vector2d kind: Qt.vector2d(0, 0)
        readonly property vector2d grey: Qt.vector2d(wasGrey ? 1 : 0, root.own ? 1 : 0)
        property var before: old
        property var after: fresh
        fragmentShader: Qt.resolvedUrl("../theme/shaders/mosh.frag.qsb")
    }
}
