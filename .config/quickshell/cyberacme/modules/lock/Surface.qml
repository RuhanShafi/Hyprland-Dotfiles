import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.theme
import qs.components
import qs.services

// One locked screen. The desktop falls into a heap, the lock screen builds up out of it,
// and unlocking puts the desktop back together.
WlSessionLockSurface {
    id: root
    color: Theme.ink
    readonly property var still: Lock.stills[screen?.name ?? ""] ?? null
    readonly property bool built: Lock.phase === "falling" ? risen : Lock.phase === "here"
    property bool risen: false
    readonly property bool wrong: Lock.state === "wrong"

    TextInput {
        id: input
        focus: true; opacity: 0; width: 1; height: 1
        echoMode: TextInput.NoEcho; maximumLength: 512
        enabled: Lock.phase !== "rising"
        // Enter while it is still checking waits for the answer.
        onTextEdited: if (Lock.state !== "checking") Lock.type(text)
        onAccepted: Lock.submit()
        Keys.onEscapePressed: { text = ""; Lock.type(""); }
        Keys.onPressed: event => {
            if (Lock.state === "checking" && ![Qt.Key_Return, Qt.Key_Enter].includes(event.key)) event.accepted = true;
            else if (event.key === Qt.Key_U && event.modifiers & Qt.ControlModifier) { text = ""; Lock.type(""); event.accepted = true; }
        }
        Connections { target: Lock; function onTypedChanged() { if (input.text !== Lock.typed) input.text = Lock.typed; } }
        Component.onCompleted: { text = Lock.typed; forceActiveFocus(); }
    }

    Item {
        id: wall
        anchors.fill: parent
        Rectangle { anchors.fill: parent; color: Theme.ink }
        Picture {
            id: picture
            anchors.fill: parent
            source: Lock.source; detail: Qt.size(root.width, root.height)
            shown: Lock.phase === "here" || Lock.phase === "falling" && root.risen
            effect: Lock.effects; fade: 700
            enter: 1100; leave: 380; cell: 6
            // Busier for a moment after a key.
            live: heap.lift > 0 ? 0.11 : 0.05
            jolt: Lock.effects ? tear.level : 0
            light: root.wrong ? Theme.mix(Theme.signal, Theme.ink, 0.25) : Theme.mix(Lock.accent, Theme.ink, 0.45)
            hot: root.wrong ? Theme.signal : Theme.bone
            onFailed: Lock.missing()
        }
        Rectangle { anchors.fill: parent; color: Theme.ink; opacity: 0.2 }
    }
    QtObject { id: tear; property real level: 0 }
    NumberAnimation { id: tearing; target: tear; property: "level"; from: 1; to: 0; duration: 800; easing.type: Easing.InQuad }

    ShaderEffect {
        id: heap
        visible: Lock.effects && high > 0
        anchors.fill: parent
        readonly property vector2d size: Qt.vector2d(width, height)
        readonly property real cell: 6
        readonly property real seed: 0.4
        property real high: 0
        property real base: 0          // it settles on the edge of the frame, in pixels
        property real lift: 0
        property real at: 0
        property real wide: 26
        readonly property real tick: ticker.at
        readonly property color color: root.wrong ? Theme.signal : Lock.accent
        readonly property color hot: Theme.bone
        readonly property color spark: Theme.acid
        fragmentShader: Qt.resolvedUrl("../../theme/shaders/heap.frag.qsb")
        Timer { id: ticker; property int at: 0; interval: 70; repeat: true; running: heap.lift > 0; onTriggered: at = (at + 1) % 500 }
        NumberAnimation { id: thrown; target: heap; property: "lift"; to: 0; duration: 420 }
        function kick(where, strength, spread) { at = where; wide = spread; thrown.stop(); lift = strength; thrown.duration = 420 * strength / 0.8; thrown.start(); }
    }
    Connections {
        target: Lock
        enabled: Lock.effects
        function onKicked() { heap.kick(face.password.x + face.password.end, 0.8, 26); }
        function onRefused() { heap.kick(root.width / 2, 1, 110); tearing.restart(); }
    }

    Build {
        id: build
        anchors.fill: parent
        shown: root.built; from: Qt.vector2d(0, 1); enter: 850; leave: 300; cell: 12
        opacity: Lock.effects || shown ? 1 : 0
        Behavior on opacity { enabled: !Lock.effects; NumberAnimation { duration: 200 } }
        Face { id: face; anchors.fill: parent; wall: wall }
    }

    ShaderEffect {
        id: desktop
        anchors.fill: parent
        visible: root.still !== null && amount < 1.12 && image.status === Image.Ready
        readonly property Image source: Image { id: image; visible: false; asynchronous: false; cache: false; source: root.still?.url ?? "" }
        readonly property vector2d size: Qt.vector2d(width, height)
        readonly property vector2d bars: Qt.vector2d(Config.bar.railSize, Config.bar.topSize)
        property real amount: !Lock.quick && (Lock.phase === "waiting" || Lock.phase === "falling") ? 0 : 1.12
        property real bar: Lock.phase === "waiting" || Lock.phase === "falling" ? 0 : 1
        readonly property real floorAt: height - heap.base - heap.high * 3
        readonly property real cell: 6
        readonly property real seed: 0.4
        readonly property color dark: Theme.ink
        readonly property color light: Lock.accent
        readonly property color hot: Theme.bone
        readonly property color spark: Theme.acid
        fragmentShader: Qt.resolvedUrl("../../theme/shaders/fall.frag.qsb")
    }

    ParallelAnimation {
        id: falling
        NumberAnimation { target: desktop; property: "amount"; from: 0; to: 1.12; duration: Lock.away }
        SequentialAnimation { PauseAnimation { duration: 250 } NumberAnimation { target: desktop; property: "bar"; from: 0; to: 1; duration: 900 } }
        SequentialAnimation {
            PauseAnimation { duration: 180 }
            NumberAnimation { target: heap; property: "high"; from: 0; to: 34; duration: 650; easing.type: Easing.OutQuad }
            PauseAnimation { duration: 250 }
            NumberAnimation { target: heap; property: "high"; to: 8; duration: 800; easing.type: Easing.InOutQuad }
        }
        SequentialAnimation { PauseAnimation { duration: 850 } NumberAnimation { target: heap; property: "base"; from: 0; to: 56; duration: 700 } }
        SequentialAnimation { PauseAnimation { duration: 520 } PropertyAction { target: root; property: "risen"; value: true } }
    }
    ParallelAnimation {
        id: rising
        NumberAnimation { target: desktop; property: "amount"; from: 1.12; to: 0; duration: Lock.back }
        NumberAnimation { target: desktop; property: "bar"; from: 1; to: 0; duration: Lock.back }
        NumberAnimation { target: heap; property: "base"; to: 0; duration: 180 }
        SequentialAnimation {
            NumberAnimation { target: heap; property: "high"; to: 30; duration: 160 }
            NumberAnimation { target: heap; property: "high"; to: 0; duration: Lock.back - 220 }
        }
    }
    function follow() {
        if (Lock.phase === "falling") falling.start();
        else if (Lock.phase === "here") { if (!falling.running) { heap.high = 8; heap.base = 56; desktop.amount = 1.12; desktop.bar = 1; } }
        else if (Lock.phase === "rising" && Lock.effects) { falling.stop(); rising.start(); }
    }
    Connections { target: Lock; function onPhaseChanged() { root.follow(); } }
    Component.onCompleted: if (Lock.phase !== "waiting") { risen = true; follow(); }
}
