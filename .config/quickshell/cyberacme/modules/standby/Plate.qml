import QtQuick
import qs.theme
import qs.components
import qs.services as S

// Where the lock screen has its password: how much is waiting, and the ways out.
Item {
    id: root
    property bool sample: false        // only to look at, in the settings menu
    property bool turned: false        // the bell on the right, when the bar is
    readonly property int all: S.Notifications.list.length
    readonly property int fresh: S.Notifications.count
    Block { x: 8; y: 8; width: 600; height: 68; topRight: 24; flipX: root.turned; color: Theme.bone }
    Rectangle {
        x: root.turned ? 540 : 8; y: 8; width: 68; height: 68; color: root.fresh > 0 ? S.Standby.accent : Theme.steel
        Glyph { anchors.centerIn: parent; width: 28; height: 28; name: S.Notifications.silenced ? "bell-off" : "bell"; color: Theme.ink }
    }
    Label { x: root.turned ? 34 : 100; y: 31; width: 240; font { pixelSize: 19; bold: root.fresh > 0 } color: Theme.ink; text: root.fresh > 0 ? root.fresh + " new" : root.all > 0 ? root.all + " earlier" : "Nothing waiting" }
    Row {
        x: root.turned ? 532 - width : 576 - width; y: 24; spacing: 6
        Press { activeFocusOnTab: !root.sample; visible: root.all > 0; height: 36; text: "Clear all"; base: Theme.ink; onPressed: S.Notifications.clear() }
        Press { activeFocusOnTab: !root.sample; height: 36; text: "Lock"; icon: "lock"; base: Theme.ink; onPressed: S.Standby.lock() }
        Press { activeFocusOnTab: !root.sample; height: 36; text: "Close"; base: Theme.ink; onPressed: S.Standby.close() }
    }
}
