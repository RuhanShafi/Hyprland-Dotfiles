import QtQuick
import Quickshell
import qs.theme
import qs.components
import qs.modules.bar

BarItem {
    implicitHeight: 54
    highlight: false
    onPrimary: Quickshell.execDetached(["wlogout"])   // until the hub is built
    Block {
        width: 48; height: 48; bottomRight: 14; color: parent.hovered ? Theme.acid : Theme.bone
        Glyph { anchors.centerIn: parent; width: 34; height: 34; name: "logo"; color: Theme.ink }
    }
}
