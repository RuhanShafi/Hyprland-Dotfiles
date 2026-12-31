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
    onPrimary: S.Notifications.toggleList()
    onSecondary: S.Notifications.toggleSilence()
    Block { anchors.fill: parent; topLeft: 10; color: root.back }
    Glyph { x: root.waiting ? 6 : 14; y: 17; width: 20; height: 20; name: S.Notifications.silenced ? "bell-off" : "bell"; color: root.front }
    Label {
        visible: root.waiting; x: 27; width: 18; y: 18; horizontalAlignment: Text.AlignHCenter
        font { bold: true; pixelSize: S.Notifications.count > 9 ? 14 : 16 }
        color: root.front; text: S.Notifications.count > 9 ? "9+" : S.Notifications.count
    }
}
