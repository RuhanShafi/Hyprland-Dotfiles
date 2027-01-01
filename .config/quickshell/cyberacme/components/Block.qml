import QtQuick
import QtQuick.Shapes
import qs.theme

// A panel with cut corners. Set the size of each cut; 0 keeps the corner square.
Item {
    id: root
    property color color: Theme.ink
    property color outline: "transparent"
    property real outlineWidth: outline.a > 0 ? Theme.stroke : 0
    property real topLeft: 0
    property real topRight: 0
    property real bottomLeft: 0
    property real bottomRight: 0
    // The same shape the other way round, for what sits on the right or at the bottom.
    property bool flipX: false
    property bool flipY: false
    readonly property var cuts: {
        const c = [topLeft, topRight, bottomRight, bottomLeft], x = flipX ? [c[1], c[0], c[3], c[2]] : c;
        return flipY ? [x[3], x[2], x[1], x[0]] : x;
    }
    default property alias content: inner.data
    readonly property real half: outlineWidth / 2

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            fillColor: root.color
            strokeColor: root.outlineWidth > 0 ? root.outline : "transparent"
            strokeWidth: root.outlineWidth > 0 ? root.outlineWidth : -1
            joinStyle: ShapePath.MiterJoin
            PathPolyline {
                readonly property real a: root.half
                readonly property real r: root.width - root.half
                readonly property real b: root.height - root.half
                path: [Qt.point(a + root.cuts[0], a), Qt.point(r - root.cuts[1], a), Qt.point(r, a + root.cuts[1]),
                    Qt.point(r, b - root.cuts[2]), Qt.point(r - root.cuts[2], b), Qt.point(a + root.cuts[3], b),
                    Qt.point(a, b - root.cuts[3]), Qt.point(a, a + root.cuts[0]), Qt.point(a + root.cuts[0], a)]
            }
        }
    }
    Item { id: inner; anchors.fill: parent }
}
