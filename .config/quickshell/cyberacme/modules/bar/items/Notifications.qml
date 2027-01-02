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
    readonly property bool lying: bar.horizontal
    implicitWidth: counts ? 60 : 44; implicitHeight: 54
    highlight: false
    readonly property bool counts: waiting && look !== "icon"
    readonly property string last: look === "app" && waiting ? S.Notifications.list[0]?.app ?? "" : ""
    Block { width: root.lying ? root.width : 48; height: root.lying ? root.height : 54; topRight: root.lying ? 0 : 12; bottomRight: 12; flipX: root.far && !root.lying; flipY: root.far && root.lying; color: root.back }
    Glyph { x: root.lying ? 12 : 24 - width / 2; visible: root.last === ""; y: root.lying ? Math.round((root.height - height) / 2) : root.counts ? 8 : 17; width: root.counts ? 18 : 20; height: width; name: S.Notifications.silenced ? "bell-off" : "bell"; color: root.front }
    Loader { active: root.last !== ""; x: root.lying ? 11 : 14; y: root.lying ? Math.round((root.height - 20) / 2) : 7; width: 20; height: 20; sourceComponent: AppGlyph { app: root.last; color: root.front } }
    Label {
        visible: root.counts; x: root.lying ? 31 : 0; y: root.lying ? Math.round((root.height - height) / 2) + 1 : 27; width: root.lying ? 24 : 48; horizontalAlignment: Text.AlignHCenter
        font { bold: true; pixelSize: 15 }
        color: root.front; text: S.Notifications.count > 9 ? "9+" : S.Notifications.count
    }
}
