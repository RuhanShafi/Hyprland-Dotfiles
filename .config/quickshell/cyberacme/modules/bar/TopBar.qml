import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.theme
import qs.config
import qs.components
import qs.services

// The bar along the top or bottom, beside the rail. Its items and their order come from Config.bar.top.
PanelWindow {
    id: root
    required property string edge
    readonly property bool far: edge === "bottom"
    readonly property bool horizontal: true
    // The items are drawn for 30, and grow with the bar.
    readonly property real grown: Config.bar.topSize / 30
    readonly property int railWidth: 0
    // Not enough width for the graphs.
    readonly property bool tight: width < 1700

    WlrLayershell.namespace: "cyberacme:top"
    WlrLayershell.layer: WlrLayer.Top
    exclusionMode: ExclusionMode.Ignore
    anchors { top: !far; bottom: far; left: true; right: true }
    margins { left: Sides.left(screen?.name ?? ""); right: Sides.right(screen?.name ?? "") }
    implicitHeight: Config.bar.topSize
    color: "transparent"                // each item brings its own background, except the opening

    // Fills the end of the bar when nothing in it stretches.
    Rectangle {
        anchors.fill: parent; color: Theme.ink
        visible: { for (let i = 0; i < items.count; i++) if (items.itemAt(i)?.item?.stretch) return false; return true; }
    }
    Row {
        id: row
        anchors.fill: parent
        // Width left over for the item that stretches.
        readonly property real spare: {
            let used = 0;
            for (let i = 0; i < items.count; i++) {
                const item = items.itemAt(i)?.item;
                if (item && item.available && !item.stretch) used += item.implicitWidth * root.grown;
            }
            return Math.max(0, width - used);
        }
        Repeater {
            id: items
            model: ScriptModel { values: Registry.usable(Config.bar.top, "top").filter(name => Registry.items[name].file !== "") }
            Build {
                id: slot
                required property string modelData
                readonly property alias item: loader.item
                height: root.height
                width: !item?.available ? 0 : item.stretch ? row.spare : item.implicitWidth * root.grown
                shown: item?.available ?? false
                clip: true
                back: item?.see ? "transparent" : Theme.ink
                Loader {
                    id: loader
                    readonly property real grown: item?.stretch ? 1 : root.grown
                    scale: grown; transformOrigin: Item.TopLeft
                    Component.onCompleted: setSource(Registry.items[slot.modelData].file, { moduleId: slot.modelData, bar: root })
                    onLoaded: {
                        item.width = Qt.binding(() => slot.width / loader.grown); item.height = Qt.binding(() => slot.height / loader.grown);
                        item.place = Qt.binding(() => slot.x);
                    }
                }
            }
        }
    }
}
