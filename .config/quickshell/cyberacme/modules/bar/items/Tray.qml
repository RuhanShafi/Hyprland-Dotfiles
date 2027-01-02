import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import qs.theme
import qs.services
import qs.modules.bar

// Apps running in the background, as their own icons. Click opens the app, right click its menu.
BarItem {
    id: root
    readonly property bool lying: bar.horizontal
    available: SystemTray.items.values.length > 0
    highlight: false
    implicitWidth: lying ? strip.width + 12 : 48; implicitHeight: strip.height + 8
    function menu(app) {
        if (open && Popouts.app === app) { Popouts.close(); return; }
        if (!open) Popouts.toggle("tray", bar.screen.name, middle(), bar.side);
        Popouts.app = app;
    }
    Grid {
        id: strip
        anchors.centerIn: parent; columns: root.lying ? 99 : 1
        Repeater {
            model: SystemTray.items
            Item {
                id: app
                required property var modelData
                width: root.lying ? 30 : 48; height: root.lying ? 30 : 32
                Rectangle { anchors.fill: parent; color: over.containsMouse ? Theme.bone : Theme.tile; visible: over.containsMouse || (root.open && Popouts.app === app.modelData) }
                IconImage { anchors.centerIn: parent; implicitSize: 18; source: app.modelData.icon }
                Rectangle { visible: app.modelData.status === Status.NeedsAttention; x: parent.width - 9; y: 4; width: 6; height: 6; color: Theme.acid }
                MouseArea {
                    id: over
                    anchors.fill: parent; enabled: !root.preview; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: event => { if (app.modelData.hasMenu && (event.button === Qt.RightButton || app.modelData.onlyMenu)) root.menu(app.modelData); else if (event.button === Qt.LeftButton) app.modelData.activate(); }
                }
            }
        }
    }
}
