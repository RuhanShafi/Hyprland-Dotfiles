import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.theme
import qs.config
import qs.components
import qs.services

// What is in a folded group, in a row. They work the same here as on a bar, and their menus open where the group is.
Item {
    id: root
    property string group: ""          // kept, as the next one can be another
    readonly property color line: Theme.acid
    readonly property var owner: Widgets.items.find(i => i.moduleId === group && i.bar.screen.name === home) ?? null
    property string home: ""
    function read() { group = Popouts.subject; home = Popouts.screen; pretend.side = Popouts.side; pretend.spot = Popouts.at; been = false; }
    Component.onCompleted: read()
    Connections { target: Popouts; function onCurrentChanged() { if (Popouts.current === "group") root.read(); } }
    implicitWidth: Math.max(90, row.width + 32); implicitHeight: 66

    QtObject {
        id: pretend
        readonly property bool horizontal: true
        readonly property bool far: false
        readonly property bool tight: false
        readonly property bool pointed: true
        readonly property int railWidth: 0
        readonly property var screen: Quickshell.screens.find(s => s.name === root.home) ?? null
        readonly property var monitor: screen ? Hyprland.monitorFor(screen) : null
        property string side: "top"
        property real spot: 0
    }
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
                    Component.onCompleted: setSource(Qt.resolvedUrl("../bar/" + Registry.about(tile.modelData).file), { moduleId: tile.modelData, bar: pretend })
                }
                Rectangle { anchors.fill: parent; visible: tile.activeFocus && Popouts.keys; color: "transparent"; border { width: 2; color: Theme.acid } }
            }
        }
    }

    // Closes by itself once you leave, if you like. Opened by a key, only after you have been here.
    HoverHandler { id: over }
    readonly property bool near: over.hovered || (owner?.hovered ?? false)
    property bool been: false
    onNearChanged: if (near) been = true
    readonly property string closes: Widgets.get(group, "closes") ?? "click"
    Timer { interval: root.closes === "late" ? 5000 : 350; running: root.been && !root.near && root.closes !== "click" && Popouts.current === "group"; onTriggered: Popouts.close() }
}
