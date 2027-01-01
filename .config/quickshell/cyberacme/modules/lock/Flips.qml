import QtQuick
import qs.theme
import qs.components

// The quick switches.
Row {
    id: root
    property var by
    property var from
    property bool keys: false
    spacing: 8
    Repeater {
        // By name, so that a change does not make them anew.
        model: root.from.switches.length
        Press {
            id: one
            required property int index
            readonly property var about: root.from.switches[index] ?? { title: "", icon: "off", on: false, says: "" }
            width: (600 - 8 * (root.from.switches.length - 1)) / root.from.switches.length; height: 76; bare: true; selected: about.on; activeFocusOnTab: root.keys
            onPressed: root.from.flip(about.name)
            Glyph { x: 14; y: 12; width: 24; height: 24; name: one.about.icon; color: one.front }
            Label { anchors { right: parent.right; rightMargin: 14 } y: 14; font { pixelSize: 15; bold: true } color: one.front; text: one.about.says }
            Label { x: 14; y: 47; font.pixelSize: 14; color: one.front; text: one.about.title }
        }
    }
}
