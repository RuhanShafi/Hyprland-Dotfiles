import QtQuick
import QtQuick.Shapes
import qs.theme
import qs.components

// The lock screen's frame: thin and even, swelling where something sits in it. Places.qml says where.
Item {
    id: root
    required property var places
    component Poly: Shape {
        id: poly
        property var plate: null
        preferredRendererType: Shape.CurveRenderer
        ShapePath { fillColor: poly.plate?.light ? Theme.bone : Theme.ink; strokeWidth: -1; PathPolyline { path: { if (!poly.plate) return []; const all = root.places.outline(poly.plate); return all.concat([all[0]]); } } }
    }
    Shape {
        anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
        ShapePath {
            fillColor: Theme.ink; strokeWidth: -1; fillRule: ShapePath.OddEvenFill
            PathPolyline { readonly property real w: root.width; readonly property real h: root.height; path: [[0, 0], [w, 0], [w, h], [0, h], [0, 0]].map(p => Qt.point(p[0], p[1])) }
            PathPolyline { readonly property real w: root.width; readonly property real h: root.height; path: [[24, 50], [50, 24], [w - 50, 24], [w - 24, 50], [w - 24, h - 50], [w - 50, h - 24], [50, h - 24], [24, h - 50], [24, 50]].map(p => Qt.point(p[0], p[1])) }
        }
    }
    function again() { swells.again(); }
    // As many as there can be, so that none is made anew while you drag one.
    Build { id: swells; anchors.fill: parent; from: Qt.vector2d(0, 1); enter: 500; Repeater { model: 19; Poly { required property int index; anchors.fill: parent; visible: plate !== null; plate: root.places.plates[index] ?? null } } }
    // Comes and goes with the music, and keeps its place while it leaves.
    Build {
        id: song
        readonly property var plate: root.places.songPlate
        property var last: null
        onPlateChanged: if (plate) last = plate
        Component.onCompleted: last = plate
        anchors.fill: parent
        shown: plate !== null; from: Qt.vector2d(0, 1); enter: 500; leave: 300
        Poly { anchors.fill: parent; plate: song.last }
    }
}
