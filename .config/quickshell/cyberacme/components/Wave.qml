import QtQuick
import qs.theme
import qs.config

// A slow ribbon in squares of data. Changing `turn` sends it along.
ShaderEffect {
    id: root
    property color color: Theme.mix(Theme.accent, Theme.ink, 0.35)
    property real swing: 80
    property real turn: 0
    readonly property vector2d size: Qt.vector2d(width, height)
    readonly property real phase: drift.at * 0.012 + slide
    property real slide: turn
    Behavior on slide { enabled: Config.motion.enabled; NumberAnimation { duration: 700; easing.type: Easing.OutCubic } }
    // In steps, like everything else here, so that it costs little.
    Timer { id: drift; property int at: 0; interval: 90; repeat: true; running: root.visible && Config.motion.enabled; onTriggered: at++ }
    fragmentShader: Qt.resolvedUrl("../theme/shaders/wave.frag.qsb")
}
