import QtQuick
import qs.theme

// Signal strength as rising bars. Value is 0 to 1.
Item {
    id: root
    property real value: 0
    property color color: Theme.bone
    property color empty: Theme.dim
    implicitWidth: 41; implicitHeight: 22
    Repeater {
        model: 7
        Rectangle {
            required property int index
            x: index * 6; width: 4; height: 4 + index * 3; y: root.height - height
            color: index < Math.max(1, Math.round(root.value * 7)) ? root.color : root.empty
        }
    }
}
