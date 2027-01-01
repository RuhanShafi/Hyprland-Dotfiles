import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import qs.theme
import qs.config
import qs.components
import qs.services as S

// One workspace in the stack. As data until chosen, then its windows, live.
// `lift` 0 lies in the stack, 1 fills the screen.
Item {
    id: root
    required property int index
    property var photo: null           // the screen as it was, for the workspace in use
    property bool shown: true
    property real lift: 0
    readonly property bool chosen: S.Overview.chosen === index
    readonly property var windows: S.Overview.windows[index]
    readonly property bool used: windows.length > 0
    readonly property var monitor: S.Overview.monitor
    z: lift > 0 ? 100 : 10 - index

    // Everything after the chosen one moves down, so that it is seen in full.
    property real place: 26 + index * 46 + (index >= S.Overview.chosen ? 250 : 0)
    property real slide: chosen ? 70 : 120
    Behavior on place { NumberAnimation { duration: Theme.enter * 2; easing.type: Easing.OutCubic } }
    Behavior on slide { NumberAnimation { duration: Theme.enter * 2; easing.type: Easing.OutCubic } }

    // Its corners: `a` runs along the top edge, `b` down the left one.
    function between(from, to) { return from + (to - from) * lift; }
    readonly property point origin: Qt.point(between(slide, 0), between(place + 211, 0))
    readonly property point a: Qt.point(between(539, 1920), between(-211, 0))
    readonly property point b: Qt.point(between(238, 0), between(152, 1080))
    readonly property point tip: Qt.point(origin.x + a.x + b.x, origin.y + a.y + b.y) // where the line to the list starts

    Item {
        id: sheet
        width: 960; height: 540
        transform: Matrix4x4 { matrix: Qt.matrix4x4(root.a.x / 960, root.b.x / 540, 0, root.origin.x, root.a.y / 960, root.b.y / 540, 0, root.origin.y, 0, 0, 1, 0, 0, 0, 0, 1) }

        Rectangle { anchors.fill: parent; color: Theme.panel }
        Image { anchors.fill: parent; source: "file://" + S.Session.wall; asynchronous: true; cache: false; fillMode: Image.PreserveAspectCrop }
        readonly property string on: root.monitor?.name ?? ""
        Rectangle { y: S.Sides.bottom(sheet.on) > 0 ? 540 - height : 0; width: 960; height: S.Sides.size(sheet.on, "top") / 2; color: Theme.ink }
        Rectangle { x: S.Sides.right(sheet.on) > 0 ? 960 - width : 0; width: S.Sides.size(sheet.on, "rail") / 2; height: 540; color: Theme.ink }
        Repeater {
            model: ScriptModel { values: root.windows.slice().sort((p, q) => ((p.lastIpcObject?.floating ?? false) - (q.lastIpcObject?.floating ?? false)) || (q.lastIpcObject?.focusHistoryID ?? 0) - (p.lastIpcObject?.focusHistoryID ?? 0)) }
            Rectangle {
                id: pane
                required property var modelData
                readonly property var about: modelData.lastIpcObject
                readonly property real unit: 960 / Math.max(1, (root.monitor?.width ?? 1920) / (root.monitor?.scale ?? 1))
                x: ((about?.at?.[0] ?? 0) - (root.monitor?.x ?? 0)) * unit; y: ((about?.at?.[1] ?? 0) - (root.monitor?.y ?? 0)) * unit
                width: (about?.size?.[0] ?? 0) * unit; height: (about?.size?.[1] ?? 0) * unit
                color: Theme.ink
                AppGlyph { anchors.centerIn: parent; width: 60; height: 60; app: S.Overview.app(pane.modelData); arrive: false; visible: !view.hasContent }
                property bool again: false
                // A window that changes size stops the capture, so start another.
                Timer { interval: 200; repeat: true; running: S.Overview.open && !view.hasContent; onTriggered: { pane.again = true; pane.again = false; } }
                ScreencopyView { id: view; anchors.fill: parent; captureSource: pane.again ? null : pane.modelData.wayland; live: root.chosen && S.Overview.open && root.lift === 0 }
                // In the stack, a plain shape with its symbol reads better than a dark window.
                Rectangle {
                    anchors.fill: parent; visible: !root.chosen
                    color: Qt.alpha(Theme.accent, 0.3); border { width: 10; color: Theme.bone }
                    AppGlyph { anchors { right: parent.right; bottom: parent.bottom; margins: 40 } width: 110; height: 110; app: S.Overview.app(pane.modelData); arrive: false }
                }
            }
        }
        ShaderEffectSource { anchors.fill: parent; visible: root.photo !== null; sourceItem: root.photo }

        layer { enabled: true; smooth: true; mipmap: true; textureSize: root.chosen ? Qt.size(1920, 1080) : Qt.size(960, 540) }
        layer.effect: ShaderEffect {
            readonly property vector2d size: Qt.vector2d(960, 540)
            readonly property vector2d shape: size
            readonly property real cell: 10
            property real reveal: root.shown ? 1 : 0
            Behavior on reveal { enabled: Config.motion.enabled; NumberAnimation { duration: root.shown ? 420 + root.index * 40 : 220 } }
            property real raw: root.chosen ? 0 : 1
            Behavior on raw { enabled: Config.motion.enabled; NumberAnimation { duration: 380 } }
            readonly property real live: root.lift > 0 || !Config.motion.enabled ? 0 : root.chosen ? 0.05 : 0.12
            readonly property real tick: clock.tick
            readonly property real seed: root.index * 0.37
            readonly property color dark: Theme.ink
            readonly property color light: root.used ? Theme.mix(Theme.accent, Theme.ink, 0.35) : Theme.mix(Theme.tile, Theme.ink, 0.1)
            readonly property color hot: root.used ? Theme.mix(Theme.bone, Theme.ink, 0.15) : Theme.mix(Theme.tile, Theme.bone, 0.12)
            readonly property real jolt: 0
            fragmentShader: Qt.resolvedUrl("../../theme/shaders/data.frag.qsb")
        }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (root.chosen) S.Overview.go(root.index); else S.Overview.choose(root.index) }
    }
    Timer { id: clock; property real tick: root.index * 90; interval: 70; repeat: true; running: S.Overview.open && root.lift === 0 && Config.motion.enabled; onTriggered: tick++ }

    Shape {
        visible: root.lift < 1 && root.shown
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            fillColor: "transparent"; joinStyle: ShapePath.MiterJoin
            strokeColor: root.chosen ? Theme.acid : root.used ? Theme.steel : Theme.dim
            strokeWidth: root.chosen ? 4 * (1 - root.lift) + 0.01 : 1.5
            PathPolyline {
                path: [root.origin, Qt.point(root.origin.x + root.a.x, root.origin.y + root.a.y), root.tip, Qt.point(root.origin.x + root.b.x, root.origin.y + root.b.y), root.origin]
            }
        }
    }
}
