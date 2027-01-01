import QtQuick
import qs.theme

// A strip of blocks, each with a colour of its own.
Row {
    id: root
    property int count: 48
    property var tint: i => Theme.bone
    spacing: 3
    Repeater { model: root.count; Rectangle { required property int index; width: (root.width - (root.count - 1) * root.spacing) / root.count; height: root.height; color: root.tint(index) } }
}
