import QtQuick
import qs.theme

// A measuring scale from 0 to 1 with a marker above it.
Item {
    id: root
    property real value: 0
    property int count: 41
    property bool active: true
    readonly property real level: Math.max(0, Math.min(1, isNaN(value) ? 0 : value))
    readonly property real pitch: (width - 5) / (count - 1)
    implicitWidth: 298; implicitHeight: 60

    Repeater {
        model: root.count
        Rectangle {
            required property int index
            readonly property real tall: index % 10 === 0 ? 1 : index % 5 === 0 ? 0.72 : 0.48
            x: Math.round(index * root.pitch); width: 5; height: Math.round((root.height - 14) * tall); y: root.height - height
            color: root.active && index <= Math.round(root.level * (root.count - 1)) ? Theme.bone : Theme.dim
        }
    }
    Block {
        width: 16; height: 11; bottomLeft: 8; bottomRight: 8
        x: Math.round(root.level * (root.width - 5) + 2.5 - 8)
        color: root.active ? Theme.acid : Theme.quiet
    }
}
