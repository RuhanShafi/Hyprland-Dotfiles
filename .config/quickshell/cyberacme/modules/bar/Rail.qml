import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.theme
import qs.config
import qs.components
import qs.services

// The bar down the left or right. Its items and their order come from Config.bar.rail.
PanelWindow {
    id: root
    required property string edge
    readonly property bool far: edge === "right"
    readonly property bool horizontal: false
    readonly property int railWidth: Config.bar.railSize
    // The items are drawn for 48, and grow with the bar.
    readonly property real grown: Config.bar.railSize / 48
    readonly property var monitor: Hyprland.monitorFor(screen)
    // Not enough height for full-size workspaces.
    readonly property bool tight: height < 370 + 50 * Workspaces.shown(monitor).length

    WlrLayershell.namespace: "cyberacme:rail"
    WlrLayershell.layer: WlrLayer.Top
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; left: !far; right: far; bottom: true }
    implicitWidth: railWidth
    color: "transparent"                // each item brings its own background, except the opening

    readonly property var spots: {
        const found = {};
        for (let i = 0; i < items.count; i++) {
            const slot = items.itemAt(i);
            if (slot && slot.height > 0 && ["menu", "notifications"].includes(slot.modelData)) found[slot.modelData] = { y: slot.y, height: slot.height };
        }
        return found;
    }
    onSpotsChanged: Sides.note(screen.name, spots)

    // Fills the end of the bar when nothing in it stretches.
    Rectangle {
        anchors.fill: parent; color: Theme.ink
        visible: { for (let i = 0; i < items.count; i++) if (items.itemAt(i)?.item?.stretch) return false; return true; }
    }
    Column {
        id: column
        anchors.fill: parent
        // Height left over for the item that stretches.
        readonly property real spare: {
            let used = 0;
            for (let i = 0; i < items.count; i++) {
                const item = items.itemAt(i)?.item;
                if (item && item.available && !item.stretch) used += item.implicitHeight * root.grown;
            }
            return Math.max(0, height - used);
        }
        Repeater {
            id: items
            model: ScriptModel { values: Registry.usable(Config.bar.rail, "rail").filter(name => Registry.items[name].file !== "") }
            Build {
                id: slot
                required property string modelData
                readonly property alias item: loader.item
                width: root.railWidth
                height: !item?.available ? 0 : item.stretch ? column.spare : item.implicitHeight * root.grown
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
                        item.place = Qt.binding(() => slot.y);
                    }
                }
            }
        }
    }
}
