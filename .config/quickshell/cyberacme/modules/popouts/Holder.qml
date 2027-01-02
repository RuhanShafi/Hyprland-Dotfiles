import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.services

// What a folded group and the drawer share: the widgets in them work the same as on a bar, and their menus open where it is.
Item {
    id: holder
    property string popout: "group"
    property string group: ""          // kept, as the next one can be another
    property string home: ""
    readonly property alias pretend: pretend
    readonly property var owner: Widgets.items.find(i => i.moduleId === group && i.bar.screen.name === home) ?? null
    function read() { group = popout === "group" ? Popouts.subject : popout; home = Popouts.screen; pretend.side = Popouts.side; pretend.spot = Popouts.at; been = false; }
    Component.onCompleted: read()
    Connections { target: Popouts; function onCurrentChanged() { if (Popouts.current === holder.popout) holder.read(); } }
    QtObject {
        id: pretend
        readonly property bool horizontal: true
        readonly property bool far: false
        readonly property bool tight: false
        readonly property bool pointed: true
        readonly property bool drawer: holder.popout === "drawer"
        readonly property int railWidth: 0
        readonly property var screen: Quickshell.screens.find(s => s.name === holder.home) ?? null
        readonly property var monitor: screen ? Hyprland.monitorFor(screen) : null
        property string side: "top"
        property real spot: 0
    }

    // Closes by itself once you leave, if you like. Opened by a key, only after you have been here.
    HoverHandler { id: over }
    readonly property bool near: over.hovered || (owner?.hovered ?? false)
    property bool been: false
    onNearChanged: if (near) been = true
    readonly property string closes: Widgets.get(group, "closes") ?? "click"
    Timer { interval: holder.closes === "late" ? 5000 : 350; running: holder.been && !holder.near && holder.closes !== "click" && Popouts.current === holder.popout; onTriggered: Popouts.close() }
}
