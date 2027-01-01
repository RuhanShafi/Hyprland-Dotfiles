import QtQuick
import Quickshell.Services.SystemTray
import qs.theme
import qs.components
import qs.modules.bar

BarItem {
    id: root
    readonly property color front: open ? Theme.ink : Theme.bone
    available: SystemTray.items.values.length > 0
    implicitHeight: 42
    Rectangle { width: 48; height: 38; y: 2; color: Theme.bone; visible: root.open }
    Glyph { x: 7; y: 12; width: 18; height: 18; name: root.open !== root.far ? "chevron-left" : "chevron-right"; color: root.front }
    Label { x: 26; width: 18; y: 12; horizontalAlignment: Text.AlignHCenter; font.bold: true; color: root.front; text: SystemTray.items.values.length }
}
