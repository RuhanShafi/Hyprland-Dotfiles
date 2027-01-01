import QtQuick
import qs.theme
import qs.components
import qs.services as S
import qs.modules.bar

// In colour while something is waiting.
BarItem {
    id: root
    readonly property bool waiting: S.Notifications.count > 0
    readonly property color back: hovered ? Theme.acid : waiting && !S.Notifications.silenced ? Theme.accent : Theme.tile
    readonly property color front: Theme.on(back)
    implicitHeight: 54
    highlight: false
    onSecondary: S.Notifications.toggleSilence()
    Block { width: 48; height: 54; topRight: 12; bottomRight: 12; flipX: root.far; color: root.back }
    Glyph { x: 24 - width / 2; y: root.waiting ? 8 : 17; width: root.waiting ? 18 : 20; height: width; name: S.Notifications.silenced ? "bell-off" : "bell"; color: root.front }
    Label {
        visible: root.waiting; y: 27; width: 48; horizontalAlignment: Text.AlignHCenter
        font { bold: true; pixelSize: 15 }
        color: root.front; text: S.Notifications.count > 9 ? "9+" : S.Notifications.count
    }
}
