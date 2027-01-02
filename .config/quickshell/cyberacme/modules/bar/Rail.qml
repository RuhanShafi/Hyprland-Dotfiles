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
    readonly property int railWidth: Sides.deep(screen?.name ?? "", "rail")
    // The items are drawn for 48, and grow with the bar.
    readonly property real grown: Sides.deep(screen?.name ?? "", "rail") / 48
    readonly property var monitor: Hyprland.monitorFor(screen)
    // Not enough height for full-size workspaces.
    readonly property bool tight: height < 370 + 50 * Workspaces.shown(monitor, Widgets.get("workspaces", "count")).length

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

    readonly property string side: "rail"
    readonly property var names: Bars.on(screen?.name ?? "", "rail")
    // How long each is, and how much smaller when there are too many.
    readonly property var parts: Bars.measure(names, items, height, grown)

    // When there is no room: which ones are down to an icon, from how long they are in full.
    property var natural: ({})
    function learn(name, long) { if (natural[name] !== long) natural = Object.assign({}, natural, { [name]: long }); }
    readonly property string tightened: JSON.stringify(Bars.tighten(names, natural, height, grown))
    readonly property var short: JSON.parse(tightened)

    // Hidden until you point at the edge: it comes apart, and leaves a thin strip to point at.
    readonly property bool up: Bars.needed(screen?.name ?? "") || pointed
    mask: Region { item: root.up ? whole : strip }
    Item { id: whole; anchors.fill: parent }
    Item { id: strip; x: root.far ? parent.width - width : 0; width: 3; height: parent.height }

    // For the widgets that only show while you point at the bar. They stay a moment longer.
    property bool pointed: false
    HoverHandler { id: over; onHoveredChanged: if (hovered) { root.pointed = true; leaving.stop(); } else leaving.restart() }
    Timer { id: leaving; interval: 700; onTriggered: root.pointed = over.hovered }

    // Fills the end of the bar when nothing in it stretches.
    Rectangle {
        anchors.fill: parent; color: Theme.ink
        visible: !root.parts.filled && root.up
    }
    Column {
        id: column
        anchors.fill: parent
        Repeater {
            id: items
            model: ScriptModel { values: root.names }
            Build {
                id: slot
                required property string modelData
                readonly property alias item: loader.item
                width: root.railWidth
                height: root.parts.size[modelData] ?? 0
                shown: (item?.there ?? false) && root.up
                clip: true
                back: !root.up || item?.see ? "transparent" : Theme.ink
                Loader {
                    id: loader
                    readonly property real grown: item?.stretch ? 1 : root.grown * root.parts.fit
                    scale: grown; transformOrigin: Item.TopLeft
                    Component.onCompleted: setSource(Registry.about(slot.modelData).file, { moduleId: slot.modelData, bar: root })
                    onLoaded: {
                        item.width = Qt.binding(() => slot.width / loader.grown); item.height = Qt.binding(() => slot.height / loader.grown);
                        item.place = Qt.binding(() => slot.y);
                    }
                }
            }
        }
    }
}
