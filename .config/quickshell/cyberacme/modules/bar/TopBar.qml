import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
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
    readonly property real grown: Sides.deep(screen?.name ?? "", "top") / 30
    readonly property int railWidth: 0
    readonly property var monitor: Hyprland.monitorFor(screen)
    // Not enough width for the graphs.
    readonly property bool tight: width < 1700

    WlrLayershell.namespace: "cyberacme:top"
    WlrLayershell.layer: WlrLayer.Top
    exclusionMode: ExclusionMode.Ignore
    anchors { top: !far; bottom: far; left: true; right: true }
    margins { left: Sides.left(screen?.name ?? ""); right: Sides.right(screen?.name ?? "") }
    implicitHeight: Sides.deep(screen?.name ?? "", "top")
    color: "transparent"                // each item brings its own background, except the opening

    readonly property string side: "top"
    readonly property var names: Bars.on(screen?.name ?? "", "top")
    // How long each is, and how much smaller when there are too many.
    readonly property var parts: Bars.measure(names, items, width, grown)

    // When there is no room: which ones are down to an icon, from how long they are in full.
    property var natural: ({})
    function learn(name, long) { if (natural[name] !== long) natural = Object.assign({}, natural, { [name]: long }); }
    readonly property string tightened: JSON.stringify(Bars.tighten(names, natural, width, grown))
    readonly property var short: JSON.parse(tightened)

    // Hidden until you point at the edge: it comes apart, and leaves a thin strip to point at.
    readonly property bool up: Bars.needed(screen?.name ?? "") || pointed
    mask: Region { item: root.up ? whole : strip }
    Item { id: whole; anchors.fill: parent }
    Item { id: strip; y: root.far ? parent.height - height : 0; width: parent.width; height: 3 }

    // For the widgets that only show while you point at the bar. They stay a moment longer.
    property bool pointed: false
    HoverHandler { id: over; onHoveredChanged: if (hovered) { root.pointed = true; leaving.stop(); } else leaving.restart() }
    Timer { id: leaving; interval: 700; onTriggered: root.pointed = over.hovered }

    // Fills the end of the bar when nothing in it stretches.
    Rectangle {
        anchors.fill: parent; color: Theme.ink
        visible: !root.parts.filled && root.up
    }
    Row {
        id: row
        anchors.fill: parent
        Repeater {
            id: items
            model: ScriptModel { values: root.names }
            Build {
                id: slot
                required property string modelData
                readonly property alias item: loader.item
                height: root.height
                width: root.parts.size[modelData] ?? 0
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
                        item.place = Qt.binding(() => slot.x);
                    }
                }
            }
        }
    }
}
