import QtQuick
import Quickshell
import qs.theme
import qs.config
import qs.components
import qs.services
import qs.modules.bar

// How many devices are connected, and the battery of each one that says. Those come and go with the device.
BarItem {
    id: root
    readonly property int count: BluetoothInfo.connected.length
    readonly property var charged: Config.bluetooth.battery ? BluetoothInfo.charged.slice(0, 3) : []
    available: BluetoothInfo.present
    implicitHeight: 38 + rows.length * 46
    onSecondary: Quickshell.execDetached(["blueman-manager"])
    Glyph { x: parent.count > 0 ? 6 : 14; y: 9; width: 20; height: 20; name: "bluetooth"; color: BluetoothInfo.on ? Theme.bone : Theme.dim }
    Label { visible: parent.count > 0; x: 26; width: 18; y: 10; horizontalAlignment: Text.AlignHCenter; font.bold: true; text: parent.count }

    // Keeps one that left for as long as it takes to break up.
    property var rows: []
    onChargedChanged: sort()
    Component.onCompleted: sort()
    function sort() {
        const here = charged.map(d => d.address);
        rows = [...new Set(rows.concat(here))].sort();
        if (rows.length > here.length) gone.restart();
    }
    Timer { id: gone; interval: 220 * Math.max(1, Config.motion.speed); onTriggered: root.rows = root.rows.filter(a => root.charged.some(d => d.address === a)) }
    Repeater {
        model: ScriptModel { values: root.rows }
        Build {
            id: row
            required property int index
            required property string modelData
            readonly property var d: root.charged.find(d => d.address === modelData) ?? null
            // Remembered, as a device that left says nothing.
            property int percent: 0
            property string icon: "bluetooth"
            function keep() { if (d) { percent = Math.round(d.battery * 100); icon = BluetoothInfo.icon(d); } }
            onDChanged: keep()
            Component.onCompleted: keep()
            Connections { target: row.d; function onBatteryChanged() { row.keep(); } }
            readonly property color front: percent <= 15 ? Theme.signal : Theme.bone
            y: 38 + index * 46; width: 48; height: 46; shown: d !== null; from: Qt.vector2d(0, -1); cell: 4
            Glyph { x: 3; y: 5; width: 19; height: 19; name: row.icon; color: row.front }
            Label { anchors { right: parent.right; rightMargin: 3 } y: row.percent > 99 ? 8 : 6; font { bold: true; pixelSize: row.percent > 99 ? 12 : 14 } color: row.front; text: row.percent }
            SegmentBar { x: 5; y: 29; width: 39; height: 10; count: 10; spacing: 1; value: row.percent / 100; color: row.front; empty: Theme.dim }
        }
    }
}
