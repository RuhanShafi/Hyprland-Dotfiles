import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import qs.theme
import qs.config
import qs.components
import qs.services

// What is in the drawer: widgets with their names, two beside each other when they fit, and the system tray as a list of apps.
// The widgets work the same here as on a bar.
Holder {
    id: root
    popout: "drawer"
    readonly property color line: Theme.acid
    // What lives here, and what only waits here until it is in use.
    readonly property var names: [...new Set(Bars.members("drawer").concat(Bars.resting(home)))]
    // How much of a row each needs: "half", "full", or "" while it is not there. One that would be alone gets all of it.
    property var needs: ({})
    function say(name, need) { if (needs[name] !== need) needs = Object.assign({}, needs, { [name]: need }); }
    readonly property var alone: {
        const out = [];
        let waiting = "";
        for (const n of names) {
            const need = n === "tray" ? "full" : needs[n] ?? "";
            if (need === "half") waiting = waiting === "" ? n : "";
            else if (need === "full") { if (waiting !== "") out.push(waiting); waiting = ""; }
        }
        return waiting === "" ? out : out.concat(waiting);
    }
    property real unfolded: 0
    readonly property bool bare: names.every(n => n === "tray" ? SystemTray.items.values.length === 0 : (needs[n] ?? "") === "")
    implicitHeight: 62 + flow.height + 18
    function edit() { if (!Widgets.editNamed("drawer")) { Settings.aim = "widgets.drawer"; Settings.show(1); } }

    Label { x: 20; y: 18; role: "display"; font.pixelSize: 24; text: "Drawer" }
    Press { anchors { right: parent.right; rightMargin: 20 } y: 16; size: 13; icon: "arrange"; text: "Change"; onPressed: root.edit() }
    Flickable {
        x: 20; y: 62; width: root.width - 40; height: root.height - 62 - 18; contentHeight: flow.height; clip: true; boundsBehavior: Flickable.StopAtBounds
        Flow {
            id: flow
            width: parent.width; spacing: 6
            Label { visible: root.bare; width: parent.width; height: 40; verticalAlignment: Text.AlignVCenter; color: Theme.quiet; text: root.names.length === 0 ? "Empty. Add widgets with Change" : "Nothing to show right now" }
            Repeater {
                model: ScriptModel { values: root.names }
                Loader {
                    id: place
                    required property string modelData
                    sourceComponent: modelData === "tray" ? apps : tile
                    visible: item?.there ?? false
                    Component {
                        id: apps
                        Column {
                            readonly property bool there: list.height > 0
                            width: flow.width; spacing: 8
                            Label { topPadding: root.names[0] === "tray" ? 0 : 8; font.pixelSize: 12; color: Theme.quiet; text: "Background apps" }
                            TrayApps { id: list; width: parent.width; onUnfoldedChanged: root.unfolded = unfolded }
                        }
                    }
                    Component {
                        id: tile
                        Rectangle {
                            id: box
                            readonly property var widget: loader.item
                            readonly property bool there: widget?.there ?? false
                            readonly property real long: widget?.long ?? 0
                            readonly property real half: (flow.width - 6) / 2
                            readonly property string need: !there ? "" : long <= half ? "half" : "full"
                            onNeedChanged: root.say(place.modelData, need)
                            Component.onCompleted: root.say(place.modelData, need)
                            width: need === "half" && !root.alone.includes(place.modelData) ? half : flow.width; height: 62; color: hand.containsMouse || (widget?.hovered ?? false) ? Theme.mix(Theme.tile, Theme.bone, 0.1) : Theme.tile; clip: true
                            activeFocusOnTab: there
                            Keys.onReturnPressed: Widgets.click(widget, "left")
                            Keys.onEnterPressed: Widgets.click(widget, "left")
                            Keys.onSpacePressed: Widgets.click(widget, "left")
                            // Beside the widget is the widget too.
                            MouseArea {
                                id: hand
                                anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                                onClicked: event => Widgets.click(box.widget, event.button === Qt.RightButton ? "right" : event.button === Qt.MiddleButton ? "middle" : "left")
                            }
                            Label { x: 12; y: 8; width: parent.width - 24; font.pixelSize: 12; color: Theme.quiet; text: Widgets.title(place.modelData) }
                            Loader {
                                id: loader
                                y: 27; width: box.long; height: 30; transformOrigin: Item.Left; scale: Math.min(1, box.width / Math.max(1, box.long))
                                Component.onCompleted: setSource(Qt.resolvedUrl("../bar/" + Registry.about(place.modelData).file), { moduleId: place.modelData, bar: root.pretend })
                            }
                            Rectangle { anchors.fill: parent; visible: box.activeFocus && Popouts.keys; color: "transparent"; border { width: 2; color: Theme.acid } }
                        }
                    }
                }
            }
        }
    }
}
