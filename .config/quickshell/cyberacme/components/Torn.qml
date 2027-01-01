import QtQuick
import qs.config

// Whatever is inside comes in from the right, or the left, with an edge that has fallen apart into blocks.
Item {
    id: root
    property bool shown: true
    property bool mirrored: false
    property real depth: 560           // how far the torn edge reaches
    property int enter: 420
    property int leave: 260
    property real amount: 0
    default property alias content: inner.data
    function run() {
        motion.stop();
        if (!Config.motion.enabled) { amount = shown ? 1 : 0; return; }
        motion.to = shown ? 1 : 0; motion.duration = (shown ? enter : leave) * Config.motion.speed;
        motion.easing.type = shown ? Easing.OutCubic : Easing.InCubic; motion.start();
    }
    onShownChanged: run()
    Component.onCompleted: if (shown) run()
    NumberAnimation { id: motion; target: root; property: "amount" }
    Item {
        id: inner
        anchors.fill: parent
        visible: root.amount > 0
        layer.enabled: visible && width > 0 && height > 0
        layer.effect: ShaderEffect {
            readonly property vector2d size: Qt.vector2d(root.width, root.height)
            readonly property real amount: root.amount
            readonly property real depth: root.depth
            readonly property real flip: root.mirrored ? 1 : 0
            fragmentShader: Qt.resolvedUrl("../theme/shaders/torn.frag.qsb")
        }
    }
}
