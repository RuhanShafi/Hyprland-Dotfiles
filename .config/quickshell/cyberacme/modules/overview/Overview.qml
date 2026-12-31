import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import qs.theme
import qs.config
import qs.components
import qs.services as S

// Every workspace at once. The screen tilts back into the stack, and the one you leave for rises out of it.
PanelWindow {
    id: root
    property real lift: 1              // 1 while the chosen workspace fills the screen
    property bool ready: false         // there is a still of the screen, so it can begin
    readonly property bool settled: ready && S.Overview.open
    property var carried: null         // the window being dragged
    property point carriedAt
    readonly property int target: {
        if (!carried || carriedAt.x < 1000) return -1;
        let y = 92;
        for (let i = 0; i < 10; i++) { y += i === S.Overview.chosen ? 244 : 80; if (carriedAt.y < y) return i === S.Overview.chosen ? -1 : i; }
        return -1;
    }

    WlrLayershell.namespace: "cyberacme:overview"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: S.Overview.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; left: true; right: true; bottom: true }
    color: "transparent"
    mask: Region { item: S.Overview.open ? all : null }

    // The workspace in use when it opened, for as long as its windows are the same.
    property int origin: -1
    property int had: -1
    Component.onCompleted: { origin = S.Overview.current; had = S.Overview.windows[origin]?.length ?? 0; }
    readonly property bool stillTrue: still.hasContent && S.Overview.windows[origin]?.length === had

    function begin() { if (ready) return; ready = true; move(0, 440); }
    function move(to, ms) {
        rise.stop();
        if (!Config.motion.enabled) { lift = to; if (to === 1) S.Overview.done(); return; }
        rise.to = to; rise.duration = ms; rise.start();
    }
    NumberAnimation { id: rise; target: root; property: "lift"; easing.type: Easing.InOutCubic; onFinished: if (!S.Overview.open) { sheet.shown = false; over.start(); } }
    Timer { id: over; interval: 240; onTriggered: S.Overview.done() }
    Connections { target: S.Overview; function onOpenChanged() { if (!S.Overview.open) root.move(1, 340); } }
    FrameAnimation { running: !root.ready && still.hasContent; onTriggered: if (currentFrame >= 2) root.begin() }
    Timer { interval: 220; running: true; onTriggered: root.begin() } // no still in time

    Item {
        id: all
        anchors.fill: parent
        focus: true
        Keys.onPressed: event => {
            event.accepted = true;
            const o = S.Overview, list = o.windows[o.chosen], plain = !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier));
            // By place on the keyboard, so that Shift does not matter.
            const digit = event.nativeScanCode >= 10 && event.nativeScanCode <= 19 ? event.nativeScanCode - 10 : -1;
            if (event.key === Qt.Key_Escape) { if (o.find !== "") o.search(""); else o.leave(); }
            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) o.enter();
            else if (event.key === Qt.Key_Backspace) o.search(o.find.slice(0, -1));
            else if (event.key === Qt.Key_Down) { if (o.find !== "") o.step(1); else o.choose((o.chosen + 1) % 10); }
            else if (event.key === Qt.Key_Up) { if (o.find !== "") o.step(-1); else o.choose((o.chosen + 9) % 10); }
            else if (event.key === Qt.Key_Tab) o.next(1);
            else if (event.key === Qt.Key_Backtab) o.next(-1);
            else if (event.key === Qt.Key_Right) { if (list.length > 0) o.picked = (o.picked + 1) % list.length; }
            else if (event.key === Qt.Key_Left) { if (list.length > 0) o.picked = (Math.max(0, o.picked) + list.length - 1) % list.length; }
            else if (digit >= 0 && plain && o.find === "") { if (event.modifiers & Qt.ShiftModifier) o.send(list[Math.max(0, o.picked)], digit); else o.go(digit); }
            else if (plain && event.text >= " " && event.text !== "\x7f") o.search((o.find + event.text).replace(/^\s+/, ""));
        }

        Build {
            id: sheet
            anchors.fill: parent
            cell: 12; enter: 1; leave: 220; from: Qt.vector2d(0, -1)

            // Under everything, and drawn, because a hidden view never captures.
            ScreencopyView { id: still; width: root.width; height: root.height; captureSource: root.screen }
            Backdrop { anchors.fill: parent; visible: root.ready }
            Item {
                id: page
                width: 1920; height: 1080; anchors.centerIn: parent
                scale: Math.min(root.width / width, root.height / height)

                WheelHandler { onWheel: event => S.Overview.choose((S.Overview.chosen + (event.angleDelta.y < 0 ? 1 : 9)) % 10) }

                // Lines from each workspace in the stack to its place in the list.
                Build {
                    anchors.fill: parent; cell: 8; from: Qt.vector2d(-1, 0); enter: 320; leave: 120
                    shown: root.settled && root.lift < 0.1
                    Repeater {
                        model: 10
                        Item {
                            id: link
                            required property int index
                            readonly property var plane: planes.itemAt(index)
                            readonly property var row: rows.itemAt(index)
                            readonly property bool chosen: S.Overview.chosen === index
                            readonly property point tip: plane?.tip ?? Qt.point(0, 0)
                            readonly property real end: 92 + (row ? row.y + row.height / 2 : 0)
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
                        visible: root.ready
                        lift: chosen ? root.lift : 0
                        photo: index === root.origin && root.stillTrue ? still : null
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
                    Find { width: 884; text: S.Overview.find; hint: "Type to find a window" }
                    Label { anchors { right: parent.right; rightMargin: 20 } y: 17; font.pixelSize: 14; color: Theme.ink; text: S.Overview.find === "" ? "Arrows, or 1 to 0" : S.Overview.matches.length === 0 ? "No window matches" : S.Overview.matches.length + " found" }
                    Item {
                        id: places
                        y: 68; width: 884; height: 964
                        // The green block slides to the one you choose.
                        Block {
                            y: S.Overview.chosen * 80; width: 884; height: 244; bottomRight: 30; color: Theme.acid
                            Behavior on y { NumberAnimation { duration: Theme.enter * 2; easing.type: Easing.OutCubic } }
                        }
                        Repeater {
                            id: rows
                            model: 10
                            Place {
                                id: place
                                width: 884; height: chosen ? 244 : 80
                                y: index * 80 + (index > S.Overview.chosen ? 164 : 0)
                                Behavior on y { NumberAnimation { duration: Theme.enter * 2; easing.type: Easing.OutCubic } }
                                target: root.target === index
                                onDragged: (window, at) => { root.carriedAt = page.mapFromItem(null, at.x, at.y); root.carried = window; }
                                onDropped: { S.Overview.send(root.carried, root.target); root.carried = null; }
                            }
                        }
                        // Opening under a resting pointer chooses nothing.
                        MouseArea {
                            anchors.fill: parent; z: -1; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            property var first: null
                            function at(y) { for (let i = 0, end = 0; i < 10; i++) { end += i === S.Overview.chosen ? 244 : 80; if (y < end) return i; } return 9; }
                            onPositionChanged: mouse => {
                                if (!first) first = Qt.point(mouse.x, mouse.y);
                                if (Math.abs(mouse.x - first.x) + Math.abs(mouse.y - first.y) > 6) S.Overview.choose(at(mouse.y));
                            }
                            onClicked: mouse => S.Overview.go(at(mouse.y))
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
        }
    }
}
