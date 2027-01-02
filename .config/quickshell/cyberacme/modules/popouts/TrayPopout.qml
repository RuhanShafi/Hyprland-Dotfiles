import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import qs.theme
import qs.components
import qs.services

// Apps running in the background. Click opens the app; right click or the arrow opens its menu.
PopupWindow {
    id: root
    required property var rail         // the bar it hangs from, which can be either
    readonly property bool high: rail.side === "top"
    readonly property bool low: high && rail.far
    property var chosen: null          // the app whose menu is open
    readonly property int rowHeight: 48

    anchor.window: rail
    readonly property real along: Math.max(0, Math.min(rail.width - 300, Popouts.at - 150))
    readonly property bool far: high ? along + 580 > rail.width : rail.far
    anchor.rect.x: high ? along - (far ? 280 : 0) : far ? -width : rail.width
    anchor.rect.y: high ? (low ? -height : rail.height) : Math.max(Sides.top(rail.screen.name) + 8, Math.min(rail.height - Sides.bottom(rail.screen.name) - height - 8, Popouts.at - height / 2))
    // On the right, menus open to the left of the list, so it always has room for one.
    implicitWidth: 300 + (chosen || far ? 280 : 0)
    mask: Region { item: listBox; Region { item: root.chosen ? menuBox : null } }
    implicitHeight: Math.max(list.height, chosen ? 40 + menu.height : 0)
    color: "transparent"
    visible: true

    HyprlandFocusGrab { active: root.visible && Popouts.current === "tray"; windows: [root, root.rail]; onCleared: Popouts.close() }

    function nameOf(item) {
        const name = item.tooltipTitle || item.title || item.id;
        // Some apps use the tooltip for their state.
        const plain = item.id === "blueman" ? "Bluetooth" : name;
        return plain.charAt(0).toUpperCase() + plain.slice(1);
    }

    Build {
        id: listBox
        x: root.far ? 280 : 0; y: root.low ? root.height - height : 0; from: root.high ? Qt.vector2d(0, root.low ? 1 : -1) : Qt.vector2d(root.far ? 1 : -1, 0)
        width: list.width; height: list.height; shown: Popouts.current === "tray"
        Block {
            id: list
            width: 300; height: 54 + SystemTray.items.values.length * root.rowHeight + 8
            outline: Theme.accent; topRight: root.high ? 0 : Theme.cut; bottomLeft: root.high ? Theme.cut : 0; flipX: !root.high && root.far; flipY: root.low
            focus: true
            Keys.onEscapePressed: Popouts.close()
            // Joined to the rail, so no line on this side.
            Rectangle { x: root.high ? 3 : root.far ? 297 : 0; width: root.high ? 294 : 3; y: root.high ? (root.low ? parent.height - 3 : 0) : 3; height: root.high ? 3 : parent.height - 6; color: Theme.ink }

            Label { x: 20; y: 18; role: "display"; font.pixelSize: 17; text: "Background apps" }
            Column {
                x: 10; y: 54; spacing: 4
                Repeater {
                    model: SystemTray.items
                    Rectangle {
                        id: row
                        required property var modelData
                        readonly property bool lit: rowMouse.containsMouse || arrow.containsMouse || root.chosen === modelData
                        readonly property color front: lit ? Theme.ink : Theme.bone
                        width: 280; height: root.rowHeight - 4
                        color: lit ? Theme.acid : Theme.tile
                        IconImage { x: 12; anchors.verticalCenter: parent.verticalCenter; implicitSize: 22; source: row.modelData.icon }
                        Label { x: 46; width: 190; anchors.verticalCenter: parent.verticalCenter; font.bold: true; color: row.front; text: root.nameOf(row.modelData) }
                        Glyph { x: 252; anchors.verticalCenter: parent.verticalCenter; width: 18; height: 18; name: root.far ? "chevron-left" : "chevron-right"; color: row.front; visible: row.modelData.hasMenu }
                        MouseArea {
                            id: rowMouse
                            anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            onClicked: event => {
                                if (event.button === Qt.RightButton || row.modelData.onlyMenu) return root.openMenu(row.modelData);
                                row.modelData.activate(); Popouts.close();
                            }
                        }
                        MouseArea {
                            id: arrow
                            x: 240; width: 40; height: parent.height; hoverEnabled: true; visible: row.modelData.hasMenu
                            onClicked: root.openMenu(row.modelData)
                        }
                    }
                }
            }
        }
    }

    property var trail: []             // submenus opened so far
    function openMenu(item) {
        trail = [];
        chosen = item.hasMenu && chosen !== item ? item : null;
    }
    QsMenuOpener { id: opener; menu: root.trail.length > 0 ? root.trail[root.trail.length - 1] : root.chosen?.menu ?? null }

    Build {
        id: menuBox
        x: root.far ? 4 : 300; from: Qt.vector2d(root.far ? 1 : -1, 0); y: root.low ? Math.max(0, root.height - menu.height - 40) : 40; width: menu.width; height: menu.height; shown: root.chosen !== null && Popouts.current === "tray"
        Block {
            id: menu
            width: 276; height: entries.height + 16
            outline: Theme.accent
            Column {
                id: entries
                x: 8; y: 8; width: 260
                Rectangle {
                    visible: root.trail.length > 0
                    width: 260; height: visible ? 34 : 0; color: back.containsMouse ? Theme.bone : "transparent"
                    Label { x: 12; anchors.verticalCenter: parent.verticalCenter; text: "Back"; font.bold: true; color: back.containsMouse ? Theme.ink : Theme.quiet }
                    MouseArea { id: back; anchors.fill: parent; hoverEnabled: true; onClicked: root.trail = root.trail.slice(0, -1) }
                }
                Repeater {
                    model: opener.children
                    Rectangle {
                        id: entry
                        required property var modelData
                        readonly property bool lit: over.containsMouse && modelData.enabled
                        width: 260; height: modelData.isSeparator ? 9 : 34
                        color: lit ? Theme.bone : "transparent"
                        Rectangle { visible: entry.modelData.isSeparator; y: 4; width: parent.width; height: 1; color: Theme.line }
                        Label {
                            visible: !entry.modelData.isSeparator
                            x: 12; width: 210; anchors.verticalCenter: parent.verticalCenter
                            // Menus mark keyboard shortcuts with an underscore.
                            text: entry.modelData.text.replace(/_(?=.)/, "")
                            color: entry.lit ? Theme.ink : entry.modelData.enabled ? Theme.bone : Theme.dim
                        }
                        Rectangle {
                            visible: entry.modelData.buttonType !== QsMenuButtonType.None
                            x: 236; anchors.verticalCenter: parent.verticalCenter; width: 12; height: 12
                            color: entry.modelData.checkState === Qt.Checked ? Theme.acid : "transparent"
                            border { width: 2; color: entry.lit ? Theme.ink : Theme.quiet }
                        }
                        Glyph { visible: entry.modelData.hasChildren; x: 234; anchors.verticalCenter: parent.verticalCenter; width: 16; height: 16; name: "chevron-right"; color: entry.lit ? Theme.ink : Theme.quiet }
                        MouseArea {
                            id: over
                            anchors.fill: parent; hoverEnabled: true; enabled: !entry.modelData.isSeparator && entry.modelData.enabled
                            onClicked: {
                                if (entry.modelData.hasChildren) root.trail = [...root.trail, entry.modelData];
                                else { entry.modelData.triggered(); Popouts.close(); }
                            }
                        }
                    }
                }
            }
        }
    }
}
