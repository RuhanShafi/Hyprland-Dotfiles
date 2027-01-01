import QtQuick
import qs.theme
import qs.config
import qs.components
import qs.services

// How busy the computer is.
Column {
    id: root
    property var by
    property var from
    spacing: 12
    component Reading: Item {
        id: reading
        property string name
        property string text
        property bool hot: false
        default property alias content: graph.data
        width: 480; height: 28
        Label { anchors.verticalCenter: parent.verticalCenter; color: root.by.soft; font.pixelSize: 16; text: reading.name }
        Item { id: graph; x: 126; width: 262; height: 28 }
        Label { anchors { right: parent.right; verticalCenter: parent.verticalCenter } color: reading.hot ? Theme.signal : root.by.front; font { pixelSize: 19; bold: true } text: reading.text }
    }
    readonly property bool hot: SystemStats.degrees >= Config.temperature.critical
    Reading { name: "Processor"; text: Math.round(SystemStats.cpu * 100) + "%"; History { width: 262; height: 28; count: 24; values: SystemStats.cpuHistory; color: root.by.front; alert: 0.9; alertColor: Theme.signal } }
    Reading { name: "Memory"; text: Math.round(SystemStats.memory * 100) + "%"; hot: SystemStats.memory > 0.95; SegmentBar { y: 5; width: 262; height: 18; count: 24; value: SystemStats.memory; color: parent.parent.hot ? Theme.signal : root.by.front; empty: root.by.faint } }
    Reading { name: "Temperature"; text: isNaN(SystemStats.degrees) ? "No sensor" : Math.round(SystemStats.degrees) + "\u00b0"; hot: root.hot; SegmentBar { y: 5; width: 262; height: 18; count: 24; value: (SystemStats.degrees - 20) / 80; color: root.hot ? Theme.signal : root.by.front; empty: root.by.faint } }
    Reading { name: "Download"; text: Network.online ? Network.short(Network.down) : "Offline"; History { width: 262; height: 28; count: 24; values: Network.downHistory; color: root.from.accent } }
}
