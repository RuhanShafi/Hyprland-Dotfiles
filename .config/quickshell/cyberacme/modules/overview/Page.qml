import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.theme
import qs.config
import qs.components
import qs.services as S

// What every kind of overview shares: a still of the screen to start from, the keys, and giving way to
// the workspace you leave for. `lift` is 1 while what you chose is where it really is on the screen.
PanelWindow {
    id: root
    property real lift: 1
    property bool ready: false         // there is a still of the screen, so it can begin
    readonly property bool settled: ready && S.Overview.open
    property bool gradual: false       // the background builds up over the still, instead of at once
    readonly property alias still: still
    readonly property alias canvas: page
    default property alias content: page.data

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

    function begin() { if (ready || !S.Overview.open) return; ready = S.Overview.begun = true; move(0, 440); }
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
        Keys.onReleased: event => { if ([Qt.Key_Super_L, Qt.Key_Super_R, Qt.Key_Meta].includes(event.key)) S.Overview.release("mod"); }
        Keys.onPressed: event => {
            event.accepted = true;
            const o = S.Overview, list = o.windows[o.chosen], plain = !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier));
            // By place on the keyboard, so that Shift does not matter.
            const digit = event.nativeScanCode >= 10 && event.nativeScanCode <= 19 ? event.nativeScanCode - 10 : -1;
            if (event.key === Qt.Key_Escape) { if (o.find !== "") o.search(""); else o.leave(); }
            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) o.enter();
            else if (event.key === Qt.Key_Backspace) o.search(o.find.slice(0, -1));
            else if (event.key === Qt.Key_Delete) S.Closing.close(list[o.picked]);
            else if (event.key === Qt.Key_Down) o.down(1);
            else if (event.key === Qt.Key_Up) o.down(-1);
            else if (event.key === Qt.Key_Tab) o.next(1);
            else if (event.key === Qt.Key_Backtab) o.next(-1);
            else if (event.key === Qt.Key_Right) o.across(1);
            else if (event.key === Qt.Key_Left) o.across(-1);
            else if (digit >= 0 && plain && o.find === "") { if (event.modifiers & Qt.ShiftModifier) o.send(list[Math.max(0, o.picked)], digit); else o.go(digit); }
            else if (plain && event.text >= " " && event.text !== "\x7f") o.search((o.find + event.text).replace(/^\s+/, ""));
        }

        Build {
            id: sheet
            anchors.fill: parent
            cell: 12; enter: 1; leave: 220; from: Qt.vector2d(0, -1)

            // Under everything, and drawn, because a hidden view never captures.
            ScreencopyView { id: still; width: root.width; height: root.height; captureSource: root.screen }
            Build { anchors.fill: parent; cell: 12; enter: root.gradual ? 460 : 1; from: Qt.vector2d(0, 1); shown: root.ready; Backdrop { anchors.fill: parent } }
            Item {
                id: page
                width: 1920; height: 1080; anchors.centerIn: parent
                scale: Math.min(root.width / width, root.height / height)
                // A touchpad sends many small steps, a wheel one big one.
                WheelHandler {
                    acceptedDevices: PointerDevice.AllDevices
                    property real sum: 0
                    onWheel: event => { const d = event.angleDelta.y; if (sum * d < 0) sum = 0; sum += d; if (Math.abs(sum) >= 110) { S.Overview.down(sum < 0 ? 1 : -1, true); sum = 0; } }
                }
            }
        }
    }
}
