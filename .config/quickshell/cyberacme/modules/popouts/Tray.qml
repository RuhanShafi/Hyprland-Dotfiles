import QtQuick
import Quickshell.Services.SystemTray
import qs.theme
import qs.components

// The system tray's own list, for when it is on a bar.
Item {
    id: root
    readonly property real unfolded: list.unfolded
    implicitHeight: 54 + (list.height || 28) + 16
    Label { x: 20; y: 18; role: "display"; font.pixelSize: 19; text: "Background apps" }
    Label { x: 20; y: 54; visible: SystemTray.items.values.length === 0; color: Theme.quiet; text: "None right now" }
    Flickable {
        x: 16; y: 54; width: root.width - 32; height: root.height - 54 - 16; contentHeight: list.height; clip: true; boundsBehavior: Flickable.StopAtBounds
        TrayApps { id: list; width: parent.width }
    }
}
