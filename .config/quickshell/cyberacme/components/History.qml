import QtQuick
import qs.theme

// Recent readings as bars, newest on the right. Values are 0 to 1.
Item {
    id: root
    property var values: []
    property int count: 12
    property real alert: 2             // values from here up use alertColor
    property color color: Theme.bone
    property color alertColor: Theme.accent
    readonly property real pitch: width / count
    implicitWidth: 48; implicitHeight: 18

    Repeater {
        model: root.count
        Rectangle {
            required property int index
            readonly property real value: root.values[root.values.length - root.count + index] ?? 0
            x: Math.round(index * root.pitch); width: Math.max(1, Math.round(root.pitch) - 1)
            height: Math.max(2, Math.round(Math.max(0, Math.min(1, value)) * root.height)); y: root.height - height
            color: value >= root.alert ? root.alertColor : root.color
        }
    }
}
