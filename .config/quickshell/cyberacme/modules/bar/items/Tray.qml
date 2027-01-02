import QtQuick
import Quickshell.Services.SystemTray
import qs.theme
import qs.components
import qs.modules.bar

BarItem {
    id: root
    readonly property color front: open ? Theme.ink : Theme.bone
    available: SystemTray.items.values.length > 0
    readonly property bool lying: bar.horizontal
    readonly property bool up: bar.side === "rail" ? false : open !== far
    implicitWidth: 52; implicitHeight: 42
    Rectangle { width: root.lying ? root.width : 48; height: root.lying ? root.height : 38; y: root.lying ? 0 : 2; color: Theme.bone; visible: root.open }
    Glyph { x: 7; y: root.lying ? Math.round((root.height - 18) / 2) : 12; width: 18; height: 18; name: root.bar.side === "top" ? (root.up ? "chevron-up" : "chevron-down") : root.open !== root.far ? "chevron-left" : "chevron-right"; color: root.front }
    Label { x: 26; width: 18; y: root.lying ? Math.round((root.height - height) / 2) : 12; horizontalAlignment: Text.AlignHCenter; font.bold: true; color: root.front; text: SystemTray.items.values.length }
}
