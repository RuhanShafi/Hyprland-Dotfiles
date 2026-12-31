import QtQuick
import qs.theme
import qs.config

// A battery with bars. Lies flat, or stands up when `upright`.
Item {
    id: root
    property real level: 0             // 0 to 1
    property bool upright: false
    property int count: 12
    readonly property bool low: level * 100 <= Config.battery.critical
    property color color: low ? Theme.signal : Theme.bone
    property color empty: Theme.dim
    readonly property int nub: 5
    implicitWidth: upright ? 34 : 172; implicitHeight: upright ? 58 : 54

    Rectangle {
        id: shell
        x: 0; y: root.upright ? root.nub : 0
        width: root.width - (root.upright ? 0 : root.nub); height: root.height - (root.upright ? root.nub : 0)
        color: "transparent"; border { color: root.color; width: 2 }
        readonly property real room: (root.upright ? height : width) - 10
        readonly property real pitch: (room + 2) / root.count
        Repeater {
            model: root.count
            Rectangle {
                required property int index
                readonly property real thick: Math.max(1, Math.round(shell.pitch - 2))
                readonly property real start: Math.round(index * shell.pitch)
                x: root.upright ? 5 : 5 + start
                y: root.upright ? shell.height - 5 - start - thick : 5
                width: root.upright ? shell.width - 10 : thick; height: root.upright ? thick : shell.height - 10
                color: index < Math.max(root.level > 0 ? 1 : 0, Math.round(root.level * root.count)) ? root.color : root.empty
            }
        }
    }
    Rectangle {
        color: root.color
        x: root.upright ? root.width * 0.3 : root.width - root.nub; y: root.upright ? 0 : root.height * 0.3
        width: root.upright ? root.width * 0.4 : root.nub; height: root.upright ? root.nub : root.height * 0.4
    }
}
