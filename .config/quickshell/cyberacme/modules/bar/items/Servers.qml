import QtQuick
import qs.theme
import qs.config
import qs.components
import qs.services
import qs.modules.bar

// How many servers and containers run. Red when one crashed, and its blocks fill while one starts.
BarItem {
    id: root
    readonly property bool alarm: Servers.alarm
    readonly property color front: alarm && !hovered ? Theme.ink : Servers.count > 0 ? Theme.bone : Theme.quiet
    available: Servers.count > 0 || alarm || open || edited || preview || (bar.drawer ?? false) || !Config.servers.hide
    implicitHeight: 46
    ownAlarm: true
    Rectangle { anchors { fill: parent; topMargin: 3; bottomMargin: 3 } visible: root.alarm && !root.hovered; color: Theme.signal }
    Glyph { x: Servers.count > 9 ? 3 : 6; y: 9; width: 20; height: 20; name: "server"; color: root.front }
    Label { x: 25; width: 21; y: 10; horizontalAlignment: Text.AlignHCenter; font.bold: true; text: Servers.count; color: root.front }
    SegmentBar {
        x: 7; y: 34; width: 34; height: 5; count: 7; spacing: 1
        property real filled: 1
        value: Servers.count === 0 ? 0 : Servers.starting ? filled : 1; color: Servers.starting && !root.alarm ? Theme.acid : root.front; empty: root.alarm && !root.hovered ? Theme.mix(Theme.signal, Theme.ink, 0.3) : Theme.dim
        NumberAnimation on filled { running: Servers.starting && Config.motion.enabled; loops: Animation.Infinite; from: 0; to: 1; duration: 1400 * Config.motion.speed }
    }
}
