import QtQuick
import Quickshell
import qs.theme
import qs.components
import qs.services
import qs.modules.bar

BarItem {
    id: root
    readonly property bool lying: bar.horizontal
    implicitWidth: 52; implicitHeight: 60
    highlight: false
    Block {
        width: 48; height: root.lying ? root.height : 54; topRight: root.lying ? 0 : 12; bottomRight: 12; flipX: root.far && !root.lying; flipY: root.far && root.lying; color: root.hovered ? Theme.acid : Theme.bone
        Glyph { anchors.centerIn: parent; width: root.lying ? 24 : 34; height: width; name: "logo"; color: Theme.ink }
    }
}
