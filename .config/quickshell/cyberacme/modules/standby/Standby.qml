import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.config
import qs.theme
import qs.components
import qs.modules.lock
import qs.services as S

// The lock screen's picture, frame and readings as an ordinary window over one screen. The desktop falls apart
// into it as when locking. To leave, it breaks up over the desktop as that is by then.
PanelWindow {
    id: root
    readonly property string on: screen?.name ?? ""
    readonly property bool falls: Config.motion.enabled && Config.lock.fall
    property bool ready: false
    property bool typing: false        // the pointer is over a notification you can answer
    // The screen you are on. Only then does it have the keys, so that it never takes what you type on another one.
    readonly property bool mine: Hyprland.focusedMonitor?.name === on
    WlrLayershell.namespace: "cyberacme:standby"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: S.Standby.open && (mine || typing) ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; left: true; right: true; bottom: true }
    color: "transparent"
    mask: Region { item: S.Standby.open ? whole : null }

    // The desktop as it was. This window is still empty then. Let go of once it has fallen.
    Item {
        id: still
        anchors.fill: parent; visible: false
        layer.enabled: root.falls
        ScreencopyView { id: camera; anchors.fill: parent; captureSource: root.falls && stage.phase !== "here" ? root.screen : null; onHasContentChanged: if (hasContent) root.start() }
    }
    function start() { if (ready) return; ready = true; stage.phase = "falling"; settled.start(); }
    Component.onCompleted: if (!falls) start()
    Timer { interval: 500; running: true; onTriggered: root.start() }
    Timer { id: settled; interval: (stage.effects ? stage.away : 0) + 900 * stage.pace; onTriggered: stage.phase = "here" }

    Build {
        id: whole
        anchors.fill: parent; focus: true
        Keys.onEscapePressed: S.Standby.close()
        shown: root.ready && S.Standby.open
        from: Qt.vector2d(0, 1); cell: 12; enter: root.falls ? 1 : 420; leave: 480
        Stage {
            id: stage
            anchors.fill: parent
            source: S.Standby.source; accent: S.Standby.accent
            calm: !Config.standby.moving
            still: camera.hasContent && phase !== "here" ? still : null
            bars: Qt.vector4d(S.Sides.left(root.on), S.Sides.top(root.on), S.Sides.right(root.on), S.Sides.bottom(root.on))
            floors: face.places.floors
            onFailed: S.Standby.missing()
            Face { id: face; which: "standby"; cards: Component { Waiting { id: waiting; down: face.places.rects.cards.down; onTypingChanged: root.typing = typing } } anchors.fill: parent; output: root.on; from: S.Standby; sign: "Standby, not locked"; gate: Component { Plate { turned: face.places.far } } }
        }
    }
}
