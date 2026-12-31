import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.theme
import qs.config
import qs.components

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
                if (item && item.available && !item.stretch) used += item.implicitWidth;
            }
            return Math.max(0, width - used);
        }
        Repeater {
            id: items
            model: Registry.usable(Config.bar.top, "top").filter(name => Registry.items[name].file !== "")
            Build {
                id: slot
                required property string modelData
                readonly property alias item: loader.item
                height: root.height
                width: !item?.available ? 0 : item.stretch ? row.spare : item.implicitWidth
                shown: item?.available ?? false
                clip: true
                back: item?.see ? "transparent" : Theme.ink
                Loader {
                    id: loader
                    Component.onCompleted: setSource(Registry.items[slot.modelData].file, { moduleId: slot.modelData, bar: root })
                    onLoaded: {
                        item.width = Qt.binding(() => slot.width); item.height = Qt.binding(() => slot.height);
                        item.place = Qt.binding(() => slot.x);
                    }
                }
            }
        }
    }
}
