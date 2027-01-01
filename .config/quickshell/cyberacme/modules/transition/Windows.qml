import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.theme
import qs.config
import qs.services

// Windows build up from squares of data and break up into them. Beside the bars, never under them.
PanelWindow {
    id: root
    required property string output
    visible: Blocks.screens[output] ?? false
    WlrLayershell.namespace: "cyberacme:blocks"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; left: true; right: true; bottom: true }
    margins { left: Sides.left(output); right: Sides.right(output); top: Sides.top(output); bottom: Sides.bottom(output) }
    color: "transparent"
    mask: Region {}

    Repeater {
        model: Blocks.all
        ShaderEffect {
            id: patch
            required property int key
            required property bool opening
            required property real px
            required property real py
            required property real pw
            required property real ph
            required property string screen
            // A little larger, to cover the border too.
            x: px - 2 - Sides.left(root.output); y: py - 2 - Sides.top(root.output); width: pw + 4; height: ph + 4
            visible: screen === root.output
            readonly property vector2d size: Qt.vector2d(width, height)
            readonly property real cell: 12
            readonly property real cut: 16
            readonly property real seed: key * 0.37 % 10
            readonly property real way: opening ? 1 : 0
            readonly property color dark: Theme.ink
            readonly property color light: Theme.mix(Theme.accent, Theme.ink, 0.45)
            readonly property color hot: Theme.bone
            property real amount: 0
            fragmentShader: Qt.resolvedUrl("../../theme/shaders/blocks.frag.qsb")
            NumberAnimation on amount { running: patch.visible && root.backingWindowVisible; from: 0; to: 1; duration: patch.opening ? 420 : 300; onFinished: Blocks.done(patch.key) }
            // In case it never gets to be seen.
            Timer { interval: 1500; running: patch.visible; onTriggered: Blocks.done(patch.key) }
        }
    }
}
