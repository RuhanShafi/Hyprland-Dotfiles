import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.theme
import qs.config

// The bar along the top, right of the rail. Its items and their order come from Config.bar.top.
PanelWindow {
    id: root
    readonly property bool horizontal: true
    readonly property int railWidth: 0
    // Not enough width for the graphs.
    readonly property bool tight: width < 1700

    WlrLayershell.namespace: "cyberacme:top"
    WlrLayershell.layer: WlrLayer.Top
    anchors { top: true; left: true; right: true }
    implicitHeight: Config.bar.topSize
    exclusiveZone: Config.bar.topSize
    color: Theme.ink

    Row {
        id: row
        anchors.fill: parent
        // Width left over for the item that stretches.
        readonly property real spare: {
            let used = 0;
            for (let i = 0; i < items.count; i++) {
                const item = items.itemAt(i)?.item;
                if (item && item.available && !item.stretch) used += item.implicitWidth;
            }
            return Math.max(0, width - used);
        }
        Repeater {
            id: items
            model: Registry.usable(Config.bar.top, "top").filter(name => Registry.items[name].file !== "")
            Loader {
                id: slot
                required property string modelData
                height: root.height
                width: !item?.available ? 0 : item.stretch ? row.spare : item.implicitWidth
                visible: item?.available ?? false
                clip: true
                Component.onCompleted: setSource(Registry.items[modelData].file, { moduleId: modelData, bar: root })
                onLoaded: { item.width = Qt.binding(() => slot.width); item.height = Qt.binding(() => slot.height); }
            }
        }
    }
}
