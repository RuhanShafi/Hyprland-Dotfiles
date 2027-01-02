import QtQuick
import Quickshell
import qs.theme
import qs.config
import qs.components
import qs.services

// What is in a folded group, in a row. They work the same here as on a bar, and their menus open where the group is.
Holder {
    id: root
    readonly property color line: Theme.acid
    implicitWidth: Math.max(90, row.width + 32); implicitHeight: 66

    Row {
        id: row
        x: 16; y: 12; spacing: 4
        Repeater {
            model: ScriptModel { values: Bars.members(root.group) }
            Rectangle {
                id: tile
                required property string modelData
                readonly property var item: loader.item
                visible: item?.there ?? false
                width: item?.long ?? 0; height: 42; color: Theme.tile; clip: true
                activeFocusOnTab: visible
                Keys.onReturnPressed: Widgets.click(item, "left")
                Keys.onEnterPressed: Widgets.click(item, "left")
                Keys.onSpacePressed: Widgets.click(item, "left")
                Loader {
                    id: loader
                    y: 6; width: parent.width; height: 30
                    Component.onCompleted: setSource(Qt.resolvedUrl("../bar/" + Registry.about(tile.modelData).file), { moduleId: tile.modelData, bar: root.pretend })
                }
                Rectangle { anchors.fill: parent; visible: tile.activeFocus && Popouts.keys; color: "transparent"; border { width: 2; color: Theme.acid } }
            }
        }
    }
}
