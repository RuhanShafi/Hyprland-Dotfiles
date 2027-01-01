import QtQuick
import Quickshell.Wayland
import qs.theme
import qs.components
import qs.services as S

// What is in one window, or its symbol until that is known.
Rectangle {
    id: root
    required property var window
    property bool live: false
    color: Theme.ink
    AppGlyph { anchors.centerIn: parent; width: 60; height: 60; app: S.Overview.app(root.window); arrive: false; visible: !view.hasContent }
    property bool again: false
    readonly property bool going: S.Closing.list.includes(window?.address ?? "")
    // A window that changes size stops the capture, so start another.
    Timer { interval: 200; repeat: true; running: S.Overview.open && !view.hasContent && !root.going; onTriggered: { root.again = true; root.again = false; } }
    ScreencopyView { id: view; anchors.fill: parent; captureSource: root.again || root.going ? null : root.window?.wayland ?? null }
    // Not `live`, which asks for every frame: see services/Closing.qml.
    Timer { interval: 66; repeat: true; running: root.live && view.hasContent && !root.going; onTriggered: view.captureFrame() }
}
