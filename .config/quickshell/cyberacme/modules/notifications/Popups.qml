import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.theme
import qs.config
import qs.components
import qs.services as S

// New notifications, coming out of the rail beside the bell, the newest closest to it. Full-screen apps cover them, except urgent ones.
PanelWindow {
    id: root
    WlrLayershell.namespace: "cyberacme:notifications"
    WlrLayershell.layer: S.Notifications.popups.some(e => e.critical) ? WlrLayer.Overlay : WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    readonly property string on: screen?.name ?? ""
    readonly property bool far: S.Sides.of(on, "rail") === "right"
    anchors { bottom: true; left: !far; right: far }
    readonly property var bell: S.Popouts.items.find(i => i.popout === "notifications" && i.bar.screen.name === S.Notifications.screen) ?? null
    // A panel open from the rail keeps its place, and these sit beside it.
    readonly property int beside: S.Popouts.screen !== S.Notifications.screen ? 0 : S.Popouts.current === "tray" ? 300 : S.Popouts.panels[S.Popouts.current]?.bar === "rail" ? S.Popouts.panels[S.Popouts.current].width : 0
    property real below: 0             // from the bottom of the bell to the bottom of the screen
    Component.onCompleted: below = Math.max(S.Sides.bottom(on), bell ? screen.height - bell.middle() - bell.height / 2 : Theme.gap)
    readonly property real away: beside > 0 ? beside + Theme.gap : 0
    margins { bottom: below; left: S.Sides.left(on) + away; right: S.Sides.right(on) + away }
    // Tells the on-screen display how much room to leave.
    Binding { target: S.Notifications; property: "stack"; value: cards.height + root.below }
    Component.onDestruction: S.Notifications.stack = 0
    implicitWidth: 420
    // Always this tall, so that it never resizes while cards come and go. Only the cards take clicks.
    implicitHeight: screen ? screen.height - S.Sides.top(on) - below - Theme.gap : 600
    color: "transparent"
    mask: Region { item: cards }

    Column {
        id: cards
        width: 420; spacing: Theme.gap
        y: root.height - height
        Behavior on y { NumberAnimation { duration: Theme.enter; easing.type: Easing.OutCubic } }
        move: Transition { NumberAnimation { properties: "y"; duration: Theme.enter; easing.type: Easing.OutCubic } }
        Repeater {
            model: ScriptModel { values: [...S.Notifications.popups].reverse() }
            Build {
                id: slot
                required property var modelData
                width: 420; height: card.implicitHeight
                from: Qt.vector2d(root.far ? 1 : -1, 0)
                shown: modelData.up && root.backingWindowVisible
                Card { id: card; width: 420; entry: slot.modelData; popup: true; far: root.far; most: 3 }
                // Waits while you point at it. Urgent ones wait for you, and so do calendar reminders if you like.
                Timer {
                    id: time
                    interval: slot.modelData.low ? Config.notifications.lowMs : Config.notifications.ms
                    running: slot.modelData.up && !slot.modelData.critical && !(Config.calendar.stay && slot.modelData.app === "calinator" && slot.modelData.actions.length > 0) && !card.hovered
                    onTriggered: slot.modelData.up = false
                }
                Connections { target: slot.modelData; function onStampChanged() { slot.again(); if (time.running) time.restart(); } }
            }
        }
    }
}
