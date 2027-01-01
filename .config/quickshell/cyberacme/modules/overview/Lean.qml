import QtQuick
import QtQuick.Shapes
import qs.theme

// A card in perspective, standing at a slant on the floor with others behind it, as in Flip 3D.
// `lift` 0 is in the stack, `back` places from the front. At 1 it lies flat where `flat` says.
Item {
    id: root
    property real lift: 0
    property real back: 0              // below 0 it comes towards you
    property rect flat: Qt.rect(0, 0, width, height)
    property real size: 0.68           // in the stack
    property point foot: Qt.point(800, 960) // lower left corner of the front one
    property real gap: 250
    property color edge: Theme.steel
    property real stroke: 1.5
    property real clear: 1             // of the edge
    default property alias content: card.data

    readonly property point eye: Qt.point(-300, -100) // everything goes towards this point
    readonly property real far: 1600
    readonly property real slant: 18 * (1 - lift) * Math.PI / 180
    function mix(a, b) { return a + (b - a) * lift; }
    readonly property real wide: flat.width * mix(size, 1)
    readonly property real tall: flat.height * mix(size, 1)
    readonly property real startX: mix(foot.x, flat.x) - eye.x
    readonly property real startY: mix(foot.y - flat.height * size, flat.y) - eye.y
    readonly property real near: 1 + mix(back * gap, 0) / far
    readonly property real more: wide * Math.sin(slant) / far // further away along its width
    readonly property real run: wide * Math.cos(slant)
    function corner(u, v) { const w = near + u * more; return Qt.point(eye.x + (startX + u * run) / w, eye.y + (startY + v * tall) / w); }

    Item {
        id: card
        width: root.width; height: root.height
        transform: Matrix4x4 {
            matrix: Qt.matrix4x4((root.eye.x * root.more + root.run) / root.width, 0, 0, root.eye.x * root.near + root.startX,
                root.eye.y * root.more / root.width, root.tall / root.height, 0, root.eye.y * root.near + root.startY,
                0, 0, 1, 0, root.more / root.width, 0, 0, root.near)
        }
    }
    // Drawn apart, so that it is sharp at any distance.
    Shape {
        visible: root.lift < 1 && root.clear > 0.5; opacity: root.clear * 2 - 1
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            fillColor: "transparent"; joinStyle: ShapePath.MiterJoin; strokeColor: root.edge; strokeWidth: root.stroke * (1 - root.lift) + 0.01
            PathPolyline { path: [root.corner(0, 0), root.corner(1, 0), root.corner(1, 1), root.corner(0, 1), root.corner(0, 0)] }
        }
    }
}
