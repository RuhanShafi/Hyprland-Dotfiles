import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.theme
import qs.config
import qs.components
import qs.services

// The bar on the left. Its items and their order come from Config.bar.rail.
PanelWindow {
    id: root
    readonly property int railWidth: Config.bar.railSize
    readonly property var monitor: Hyprland.monitorFor(screen)
    // Not enough height for full-size workspaces.
    readonly property bool tight: height < 370 + 50 * Workspaces.shown(monitor).length

    WlrLayershell.namespace: "cyberacme:rail"
    WlrLayershell.layer: WlrLayer.Top
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; left: true; bottom: true }
    implicitWidth: railWidth
    color: "transparent"                // each item brings its own background, except the opening

    IdleInhibitor { window: root; enabled: Awake.on }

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
                if (item && item.available && !item.stretch) used += item.implicitHeight;
            }
            return Math.max(0, height - used);
        }
        Repeater {
            id: items
            model: Registry.usable(Config.bar.rail, "rail").filter(name => Registry.items[name].file !== "")
            Build {
                id: slot
                required property string modelData
                readonly property alias item: loader.item
                width: root.railWidth
                height: !item?.available ? 0 : item.stretch ? column.spare : item.implicitHeight
                shown: item?.available ?? false
                clip: true
                back: item?.see ? "transparent" : Theme.ink
                Loader {
                    id: loader
                    Component.onCompleted: setSource(Registry.items[slot.modelData].file, { moduleId: slot.modelData, bar: root })
                    onLoaded: {
                        item.width = Qt.binding(() => slot.width); item.height = Qt.binding(() => slot.height);
                        item.place = Qt.binding(() => slot.y);
                    }
                }
            }
        }
    }
}
