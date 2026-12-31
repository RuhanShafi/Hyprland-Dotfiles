import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.theme
import qs.config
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
    color: Theme.ink

    IdleInhibitor { window: root; enabled: Awake.on }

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
            Loader {
                id: slot
                required property string modelData
                width: root.railWidth
                height: !item?.available ? 0 : item.stretch ? column.spare : item.implicitHeight
                visible: item?.available ?? false
                clip: true
                Component.onCompleted: setSource(Registry.items[modelData].file, { moduleId: modelData, bar: root })
                onLoaded: { item.width = Qt.binding(() => slot.width); item.height = Qt.binding(() => slot.height); }
            }
        }
    }
}
