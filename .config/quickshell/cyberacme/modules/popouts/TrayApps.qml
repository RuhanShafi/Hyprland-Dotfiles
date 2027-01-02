import QtQuick
import QtQml
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import qs.theme
import qs.components
import qs.services

// The apps in the system tray, one below the other. Click opens the app; right click or the arrow unfolds its menu.
Column {
    id: root
    spacing: 4
    readonly property real unfolded: Math.max(0, height + 4 - SystemTray.items.values.length * 48)
    function nameOf(item) {
        const name = item.tooltipTitle || item.title || item.id;
        // Some apps use the tooltip for their state.
        const plain = item.id === "blueman" ? "Bluetooth" : name;
        return plain.charAt(0).toUpperCase() + plain.slice(1);
    }
    function unfold(item) { Popouts.app = item.hasMenu && Popouts.app !== item ? item : null; }
    function start(item) { if (item.onlyMenu) { unfold(item); return; } item.activate(); Popouts.close(); }
    component Ring: Rectangle { anchors.fill: parent; visible: parent.activeFocus && Popouts.keys; color: "transparent"; border { width: 2; color: Theme.acid } }

    Repeater {
        model: SystemTray.items
        Column {
            id: app
            required property var modelData
            readonly property bool chosen: Popouts.app === modelData
            property var trail: []     // submenus opened so far
            onChosenChanged: trail = []
            Component.onDestruction: if (Popouts.app === modelData) Popouts.app = null
            width: root.width
            Rectangle {
                id: row
                readonly property bool lit: over.containsMouse || arrow.lit || app.chosen
                readonly property color front: lit ? Theme.ink : Theme.bone
                width: parent.width; height: 44
                color: app.chosen ? Theme.acid : lit ? Theme.bone : Theme.tile
                activeFocusOnTab: true
                Keys.onReturnPressed: root.start(app.modelData)
                Keys.onEnterPressed: root.start(app.modelData)
                Keys.onSpacePressed: root.start(app.modelData)
                Keys.onMenuPressed: root.unfold(app.modelData)
                IconImage { x: 12; anchors.verticalCenter: parent.verticalCenter; implicitSize: 22; source: app.modelData.icon }
                Label { x: 46; width: parent.width - 96; anchors.verticalCenter: parent.verticalCenter; font.bold: true; color: row.front; text: root.nameOf(app.modelData) }
                MouseArea {
                    id: over
                    anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: event => { if (event.button === Qt.RightButton) root.unfold(app.modelData); else root.start(app.modelData); }
                }
                Ring {}
                Item {
                    id: arrow
                    readonly property bool lit: hand.containsMouse
                    visible: app.modelData.hasMenu; x: parent.width - width; width: 44; height: parent.height
                    activeFocusOnTab: visible
                    Keys.onReturnPressed: root.unfold(app.modelData)
                    Keys.onEnterPressed: root.unfold(app.modelData)
                    Keys.onSpacePressed: root.unfold(app.modelData)
                    Glyph { anchors.centerIn: parent; width: 18; height: 18; name: app.chosen ? "chevron-up" : "chevron-down"; color: row.front }
                    MouseArea { id: hand; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.unfold(app.modelData) }
                    Ring {}
                }
            }
            // All the way down, as a menu forgets its entries once it is closed.
            QsMenuOpener { id: opener; menu: app.chosen ? app.modelData.menu : null }
            property var deepest: null
            Instantiator {
                model: ScriptModel { values: app.chosen ? app.trail : [] }
                QsMenuOpener { required property var modelData; menu: modelData }
                onObjectAdded: (at, object) => app.deepest = object
                onObjectRemoved: at => app.deepest = at > 0 ? objectAt(at - 1) : null
            }
            Build {
                shown: app.chosen; from: Qt.vector2d(0, -1); visible: app.chosen
                width: parent.width; height: app.chosen ? entries.height + 12 : 0
                Rectangle { anchors.fill: parent; color: Theme.panel }
                Rectangle { width: 3; height: parent.height; color: Theme.acid }
                Column {
                    id: entries
                    x: 9; y: 6; width: parent.width - 15
                    component Line: Rectangle {
                        id: line
                        property bool lit: false
                        property bool on: true
                        property string text
                        property bool strong: false
                        signal chosen()
                        width: parent.width; height: 32; color: lit ? Theme.bone : "transparent"
                        activeFocusOnTab: on
                        Keys.onReturnPressed: chosen()
                        Keys.onEnterPressed: chosen()
                        Keys.onSpacePressed: chosen()
                        Label { visible: text !== ""; x: 12; width: parent.width - 50; anchors.verticalCenter: parent.verticalCenter; font.bold: line.strong; text: line.text; color: line.lit ? Theme.ink : !line.on ? Theme.dim : line.strong ? Theme.quiet : Theme.bone }
                        Ring {}
                    }
                    Line {
                        visible: app.trail.length > 0; text: "Back"; strong: true; lit: back.containsMouse
                        onChosen: app.trail = app.trail.slice(0, -1)
                        MouseArea { id: back; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: parent.chosen() }
                    }
                    Repeater {
                        model: (app.deepest ?? opener).children
                        Line {
                            id: entry
                            required property var modelData
                            height: modelData.isSeparator ? 9 : 32
                            on: !modelData.isSeparator && modelData.enabled; lit: on && hover.containsMouse
                            // Menus mark keyboard shortcuts with an underscore.
                            text: modelData.isSeparator ? "" : modelData.text.replace(/_(?=.)/, "")
                            onChosen: {
                                if (modelData.hasChildren) app.trail = [...app.trail, modelData];
                                else { modelData.triggered(); Popouts.close(); }
                            }
                            Rectangle { visible: entry.modelData.isSeparator; y: 4; width: parent.width; height: 1; color: Theme.line }
                            Rectangle {
                                visible: entry.modelData.buttonType !== QsMenuButtonType.None
                                x: parent.width - 24; anchors.verticalCenter: parent.verticalCenter; width: 12; height: 12
                                color: entry.modelData.checkState === Qt.Checked ? Theme.acid : "transparent"
                                border { width: 2; color: entry.lit ? Theme.ink : Theme.quiet }
                            }
                            Glyph { visible: entry.modelData.hasChildren; x: parent.width - 26; anchors.verticalCenter: parent.verticalCenter; width: 16; height: 16; name: "chevron-right"; color: entry.lit ? Theme.ink : Theme.quiet }
                            MouseArea { id: hover; anchors.fill: parent; enabled: entry.on; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: entry.chosen() }
                        }
                    }
                }
            }
        }
    }
}
