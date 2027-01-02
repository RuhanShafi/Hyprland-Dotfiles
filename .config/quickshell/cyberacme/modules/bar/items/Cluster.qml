import QtQuick
import Quickshell
import qs.config
import qs.theme
import qs.components
import qs.services
import qs.modules.bar

// Several widgets as one: side by side in one block, or folded behind a sign. Folded, one that turns red comes out.
BarItem {
    id: root
    readonly property bool lying: bar.horizontal
    readonly property bool folded: Widgets.get(moduleId, "style") === "folded"
    readonly property string sign: Widgets.get(moduleId, "sign") ?? "symbol"
    readonly property var names: Bars.members(moduleId)
    readonly property var here: { const out = []; for (let i = 0; i < slots.count; i++) { const s = slots.itemAt(i); if (s?.item?.there) out.push(s.modelData); } return out; }
    readonly property color front: open ? Theme.ink : tone
    available: here.length > 0
    interactive: folded; highlight: folded
    implicitWidth: lying ? strip.width + (folded ? 0 : 8) : 48; implicitHeight: strip.height + (folded ? 0 : 8)

    Rectangle { visible: !root.folded; anchors { fill: parent; topMargin: root.lying ? 0 : 2; bottomMargin: root.lying ? 0 : 2; leftMargin: root.lying ? 2 : 0; rightMargin: root.lying ? 2 : 0 } color: Theme.mix(Theme.tile, Theme.bone, 0.06) }
    Grid {
        id: strip
        x: root.lying && !root.folded ? 4 : 0; y: root.lying || root.folded ? 0 : 4; columns: root.lying ? 99 : 1
        // The sign.
        Item {
            id: mark
            visible: root.folded
            readonly property bool pictured: root.sign === "symbol" || root.sign === "first"
            readonly property string words: root.sign === "name" ? Widgets.title(root.moduleId) : String(root.here.length)
            width: root.lying ? inside.width + 20 : 48; height: root.lying ? root.height : inside.height + 16
            Rectangle { anchors.fill: parent; visible: root.open; color: Theme.acid }
            Grid {
                id: inside
                anchors.centerIn: parent; columns: root.lying ? 2 : 1; spacing: root.lying ? 7 : 3; horizontalItemAlignment: Grid.AlignHCenter; verticalItemAlignment: Grid.AlignVCenter
                Glyph { visible: mark.pictured; width: 18; height: 18; name: root.sign === "first" ? Widgets.about(root.names[0] ?? "")?.icon ?? "group" : "group"; color: root.front }
                Item {
                    readonly property bool side: !root.lying && root.sign === "name"
                    width: side ? 20 : Math.min(160, text.implicitWidth); height: side ? Math.min(150, text.implicitWidth) : 18
                    Label { id: text; anchors.centerIn: parent; rotation: parent.side ? 90 : 0; width: parent.side ? parent.height : parent.width; role: root.sign === "name" ? "display" : "mono"; font { bold: true; pixelSize: root.sign === "name" ? 16 : 14 } color: root.front; text: mark.words }
                }
            }
        }
        Repeater {
            id: slots
            model: ScriptModel { values: root.names }
            Build {
                id: slot
                required property string modelData
                readonly property alias item: loader.item
                readonly property bool out: (item?.there ?? false) && (!root.folded || item.edited || (Widgets.get(root.moduleId, "out") && item.mood === 2))
                readonly property real long: out ? item.long : 0
                visible: long > 0
                width: root.lying ? long : 48; height: root.lying ? root.height : long
                shown: out; clip: true
                Loader {
                    id: loader
                    anchors.fill: parent
                    Component.onCompleted: setSource(Registry.about(slot.modelData).file.replace("items/", ""), { moduleId: slot.modelData, bar: root.bar, preview: root.preview })
                    onLoaded: item.place = Qt.binding(() => root.place + strip.x + (root.lying ? slot.x : slot.y))
                }
            }
        }
    }

    // Opens under the pointer when you like.
    readonly property bool pointed: folded && hovered && !preview && Widgets.get(moduleId, "opens") === "point"
    onPointedChanged: if (pointed) wait.restart(); else wait.stop()
    Timer { id: wait; interval: 180; onTriggered: if (["", "group"].includes(Popouts.current) && !root.open) Widgets.openGroup(root) }
}
