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
                path: [Qt.point(a + root.topLeft, a), Qt.point(r - root.topRight, a), Qt.point(r, a + root.topRight),
                    Qt.point(r, b - root.bottomRight), Qt.point(r - root.bottomRight, b), Qt.point(a + root.bottomLeft, b),
                    Qt.point(a, b - root.bottomLeft), Qt.point(a, a + root.topLeft), Qt.point(a + root.topLeft, a)]
            }
        }
    }
    Item { id: inner; anchors.fill: parent }
}
