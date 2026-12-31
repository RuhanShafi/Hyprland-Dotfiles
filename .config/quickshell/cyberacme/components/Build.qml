import QtQuick
import qs.theme
import qs.config

// Whatever is inside builds itself out of blocks when `shown`, and breaks up when not.
// The shell's standard way for a panel to come and go. For symbols, use Glyph or Mosh.
Item {
    id: root
    property bool shown: true
    property vector2d from: Qt.vector2d(-1, 0) // side it comes from
    property real cell: 6
    property color back: "transparent" // always there behind it, without the effect
    property int enter: 300
    property int leave: 200
    property real amount: 0            // 0 nothing, 1 complete
    readonly property bool gone: amount === 0
    property real seed: 0
    default property alias content: inner.data

    // Builds it once more, for new content in the same place.
    function again() { if (shown) { amount = 0.25; run(); } }
    function run() {
        motion.stop();
        if (!Config.motion.enabled) { amount = shown ? 1 : 0; return; }
        seed = Math.random();
        motion.to = shown ? 1 : 0;
        motion.duration = Math.max(1, (shown ? enter : leave) * Math.abs(motion.to - amount));
        motion.start();
    }
    onShownChanged: run()
    Component.onCompleted: if (shown) run()
    NumberAnimation { id: motion; target: root; property: "amount" }

    Rectangle { anchors.fill: parent; visible: root.shown || !root.gone; color: root.back }
    Item {
        id: inner
        anchors.fill: parent
        visible: root.amount > 0
        // Only goes through the shader while it moves.
        layer.enabled: root.amount > 0 && root.amount < 1 && width > 0 && height > 0
        layer.effect: ShaderEffect {
            readonly property vector2d size: Qt.vector2d(root.width, root.height)
            readonly property vector2d from: root.from
            readonly property real amount: root.amount
            readonly property real cell: root.cell
            readonly property real seed: root.seed
            fragmentShader: Qt.resolvedUrl("../theme/shaders/build.frag.qsb")
        }
    }
}
