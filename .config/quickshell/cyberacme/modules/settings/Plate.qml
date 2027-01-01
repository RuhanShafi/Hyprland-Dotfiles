import QtQuick
import QtQuick.Shapes
import qs.theme
// Any shape with straight edges, from a list of points.
Shape {
    id: root
    property var points: []
    property color color: Theme.tile
    property color edge: Theme.ink
    property real line: 2
    preferredRendererType: Shape.CurveRenderer
    ShapePath { fillColor: root.color; strokeColor: root.edge; strokeWidth: root.line; joinStyle: ShapePath.MiterJoin; PathPolyline { path: root.points.concat([root.points[0]]) } }
}
