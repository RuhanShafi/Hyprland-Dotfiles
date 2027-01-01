import QtQuick
import Quickshell
import qs.theme
import qs.components
import qs.services
import qs.modules.bar

BarItem {
    id: root
    implicitHeight: 60
    highlight: false
    onPrimary: Settings.toggle()
    onSecondary: Session.toggle()
    Block {
        width: 48; height: 54; topRight: 12; bottomRight: 12; flipX: root.far; color: parent.hovered ? Theme.acid : Theme.bone
        Glyph { anchors.centerIn: parent; width: 34; height: 34; name: "logo"; color: Theme.ink }
    }
}
