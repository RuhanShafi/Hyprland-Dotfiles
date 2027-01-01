import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services

// A still of the old workspace that falls apart over the new one. Beside the bars, never under them.
PanelWindow {
    id: root
    required property string output
    // Kept ready but hidden, so that the first switch is as quick as the rest.
    readonly property bool running: Switching.screen === output
    visible: running
    WlrLayershell.namespace: "cyberacme:transition"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; left: true; right: true; bottom: true }
    margins { left: Sides.left(output); right: Sides.right(output); top: Sides.top(output); bottom: Sides.bottom(output) }
    color: "transparent"
    property real seed: 0
    onRunningChanged: if (running) seed = Math.random()
    mask: Region {}

    Item {
        id: still
        anchors.fill: parent
        clip: true
        ScreencopyView {
            id: copy
            x: -Sides.left(root.output); y: -Sides.top(root.output)
            width: root.screen.width; height: root.screen.height
            captureSource: root.running ? root.screen : null
        }
        layer.enabled: true
        layer.effect: ShaderEffect {
            visible: copy.hasContent
            readonly property vector2d size: Qt.vector2d(root.width, root.height)
            readonly property real way: Switching.way
            property real amount: 0
            readonly property real cell: 12
            readonly property real seed: root.seed
            fragmentShader: Qt.resolvedUrl("../../theme/shaders/switch.frag.qsb")
            NumberAnimation on amount {
                running: root.running && Switching.switched; from: 0; to: 1; duration: 380; easing.type: Easing.OutSine
                onFinished: Switching.done()
            }
        }
    }
    // Switches once the still is really on screen.
    FrameAnimation {
        running: root.running && copy.hasContent && !Switching.switched
        onTriggered: if (currentFrame >= 2) Switching.finish()
    }
}
