import QtQuick
import QtQuick.Shapes
import qs.theme
import qs.components
import qs.services as S

// Every workspace at once. The screen tilts back into the stack, and the one you leave for rises out of it.
Page {
    id: root
    property var carried: null         // the window being dragged
    property point carriedAt
    readonly property int after: S.Overview.seats.indexOf(S.Overview.chosen)
    readonly property int target: {
        if (!carried || carriedAt.x < 1000) return -1;
        let y = 92;
        for (const i of S.Overview.seats) { y += i === S.Overview.chosen ? 244 : 80; if (carriedAt.y < y) return i === S.Overview.chosen ? -1 : i; }
        return -1;
    }

    // Lines from each workspace in the stack to its place in the list.
    Build {
        anchors.fill: parent; cell: 8; from: Qt.vector2d(-1, 0); enter: 320; leave: 120
        shown: root.settled && root.lift < 0.1
        Repeater {
            model: 10
            Item {
                id: link
                required property int index
                visible: S.Overview.seats.includes(index)
                readonly property var plane: planes.itemAt(index)
                readonly property var row: rows.itemAt(index)
                readonly property bool chosen: S.Overview.chosen === index
                readonly property point tip: plane?.tip ?? Qt.point(0, 0)
                readonly property real end: (S.Overview.finds ? 92 : 24) + (row ? row.y + row.height / 2 : 0)
                readonly property color color: chosen ? Theme.acid : (plane?.used ?? false) ? Theme.steel : Theme.dim
                z: chosen ? 1 : 0
                Shape {
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        fillColor: "transparent"; strokeColor: link.color; strokeWidth: link.chosen ? 3 : 1.5
                        PathPolyline { path: [link.tip, Qt.point(912, link.tip.y), Qt.point(976, link.end), Qt.point(1000, link.end)] }
                    }
                }
                Rectangle { x: link.tip.x - 5; y: link.tip.y - 5; width: 10; height: 10; color: link.color }
            }
        }
    }

    Repeater {
        id: planes
        model: 10
        Plane {
            shown: chosen || root.settled
            visible: root.ready && rank >= 0
            lift: chosen ? root.lift : 0
            photo: index === root.origin && root.stillTrue ? root.still : null
        }
    }

    Build {
        x: 36; y: 24; width: 330; height: 100; cell: 6; from: Qt.vector2d(0, -1); leave: 140
        shown: root.settled
        Label { role: "display"; font.pixelSize: 40; text: "Overview" }
        Label { y: 54; font.pixelSize: 15; text: S.Overview.count === 1 ? "1 window open" : S.Overview.count + " windows open"; color: Theme.mix(Theme.quiet, Theme.bone, 0.4) }
    }

    Build {
        x: 1000; y: 24; width: 884; height: 1032; cell: 8; from: Qt.vector2d(0, 1); enter: 420; leave: 180
        shown: root.settled
        Find { visible: S.Overview.finds; width: 884; text: S.Overview.find; hint: "Type to find a window" }
        Label { visible: S.Overview.finds; anchors { right: parent.right; rightMargin: 20 } y: 17; font.pixelSize: 14; color: Theme.ink; text: S.Overview.find === "" ? "Arrows, or 1 to 0" : S.Overview.matches.length === 0 ? "No window matches" : S.Overview.matches.length + " found" }
        Item {
            id: places
            y: S.Overview.finds ? 68 : 0; width: 884; height: 964
            // The green block slides to the one you choose.
            Block {
                y: root.after * 80; width: 884; height: 244; bottomRight: 30; color: Theme.acid
                Behavior on y { NumberAnimation { duration: Theme.enter * 2; easing.type: Easing.OutCubic } }
            }
            Repeater {
                id: rows
                model: 10
                Place {
                    id: place
                    width: 884; height: chosen ? 244 : 80
                    rank: S.Overview.seats.indexOf(index); visible: rank >= 0
                        y: Math.max(0, rank) * 80 + (rank > root.after ? 164 : 0)
                    Behavior on y { NumberAnimation { duration: Theme.enter * 2; easing.type: Easing.OutCubic } }
                    target: root.target === index
                    onDragged: (window, at) => { root.carriedAt = root.canvas.mapFromItem(null, at.x, at.y); root.carried = window; }
                    onDropped: { S.Overview.send(root.carried, root.target); root.carried = null; }
                }
            }
            // Opening under a resting pointer chooses nothing.
            MouseArea {
                anchors.fill: parent; z: -1; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                property var first: null
                function at(y) { let end = 0; for (const i of S.Overview.seats) { end += i === S.Overview.chosen ? 244 : 80; if (y < end) return i; } return -1; }
                onPositionChanged: mouse => {
                    if (!first) first = Qt.point(mouse.x, mouse.y);
                    if (Math.abs(mouse.x - first.x) + Math.abs(mouse.y - first.y) > 6 && at(mouse.y) >= 0) S.Overview.choose(at(mouse.y));
                }
                onClicked: mouse => { if (at(mouse.y) >= 0) S.Overview.go(at(mouse.y)); }
            }
        }
    }

    Block {
        visible: root.carried !== null
        x: root.carriedAt.x + 14; y: root.carriedAt.y + 10; z: 200; width: called.implicitWidth + 74; height: 50; bottomRight: 12; color: Theme.accent
        AppGlyph { x: 14; y: 12; width: 26; height: 26; app: S.Overview.app(root.carried); color: Theme.ink; arrive: false }
        Label { id: called; x: 54; y: 14; role: "display"; font.pixelSize: 18; text: S.Apps.title(S.Overview.app(root.carried)); color: Theme.ink }
    }
}
