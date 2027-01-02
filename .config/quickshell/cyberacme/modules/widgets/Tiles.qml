import QtQuick
import qs.theme
import qs.config
import qs.components
import qs.services
import qs.modules.bar

// The looks of one widget, as they would be now. A click picks one.
Grid {
    id: root
    property string widget
    property var screen: null
    property bool tall: (Bars.bar(Bars.place(widget)) || Registry.about(widget)?.native) === "rail"
    readonly property var looks: Widgets.about(widget)?.looks ?? []
    readonly property real cell: (width - (columns - 1) * spacing) / columns
    visible: looks.length > 0
    columns: tall ? Math.max(3, looks.length) : 2; spacing: 8
    Repeater {
        model: root.looks
        Press {
            id: tile
            required property var modelData
            readonly property bool mine: Widgets.get(root.widget, "look") === modelData[0]
            bare: true; width: root.cell; height: root.tall ? 188 : 74
            onPressed: Widgets.set(root.widget, "look", modelData[0])
            Rectangle {
                x: 8; y: 8; width: parent.width - 16; height: root.tall ? 144 : 36; color: Theme.ink; clip: true
                Preview {
                    id: shape
                    anchors.centerIn: parent; name: root.widget; look: tile.modelData[0]; tall: root.tall; screen: root.screen
                    width: implicitWidth; height: implicitHeight; scale: Math.min(1, (parent.width - 4) / Math.max(1, implicitWidth), (parent.height - 4) / Math.max(1, implicitHeight))
                }
            }
            Label { x: 10; width: parent.width - 16; y: parent.height - 24; font { pixelSize: root.tall ? 12 : 14; bold: tile.mine } color: tile.lit ? Theme.ink : tile.mine ? Theme.acid : Theme.bone; text: tile.modelData[1] }
            Rectangle { anchors.fill: parent; visible: tile.mine; color: "transparent"; border { width: 3; color: Theme.acid } }
        }
    }
}
