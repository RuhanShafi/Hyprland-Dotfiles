import QtQuick
import QtQuick.Shapes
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
    readonly property bool effects: Config.overview.effects
    property real lift: 0
    readonly property bool chosen: S.Overview.chosen === index
    readonly property var windows: S.Overview.windows[index]
    readonly property bool used: windows.length > 0
    readonly property int rank: S.Overview.seats.indexOf(index)
    readonly property int after: S.Overview.seats.indexOf(S.Overview.chosen)
    // With fewer of them there is more room for each.
    readonly property real step: Math.min(110, 414 / Math.max(1, S.Overview.seats.length - 1))
    z: lift > 0 ? 100 : 10 - index

    // Everything after the chosen one moves down, so that it is seen in full.
    property real place: 26 + (414 - step * (S.Overview.seats.length - 1)) / 2 + Math.max(0, rank) * step + (rank >= after ? 250 : 0)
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
        width: 960; height: 540; opacity: root.effects || root.shown ? 1 : 0
        Behavior on opacity { enabled: Config.motion.enabled; NumberAnimation { duration: 220 } }
        transform: Matrix4x4 { matrix: Qt.matrix4x4(root.a.x / 960, root.b.x / 540, 0, root.origin.x, root.a.y / 960, root.b.y / 540, 0, root.origin.y, 0, 0, 1, 0, 0, 0, 0, 1) }

        Desk { anchors.fill: parent; place: root.index; live: root.chosen && S.Overview.open && root.lift === 0; plain: root.effects && !root.chosen; photo: root.photo }

        layer { enabled: true; smooth: true; mipmap: true; textureSize: root.chosen ? Qt.size(1920, 1080) : Qt.size(960, 540) }
        layer.effect: ShaderEffect {
            readonly property vector2d size: Qt.vector2d(960, 540)
            readonly property vector2d shape: size
            readonly property real cell: 10
            property real reveal: root.shown || !root.effects ? 1 : 0
            Behavior on reveal { enabled: Config.motion.enabled; NumberAnimation { duration: root.shown ? 420 + root.index * 40 : 220 } }
            property real raw: root.chosen || !root.effects ? 0 : 1
            Behavior on raw { enabled: Config.motion.enabled; NumberAnimation { duration: 380 } }
            readonly property real live: !root.effects || root.lift > 0 || !Config.motion.enabled ? 0 : root.chosen ? 0.05 : 0.12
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
    Timer { id: clock; property real tick: root.index * 90; interval: 70; repeat: true; running: root.effects && S.Overview.open && root.lift === 0 && Config.motion.enabled; onTriggered: tick++ }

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
