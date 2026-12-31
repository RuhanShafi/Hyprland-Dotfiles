import QtQuick
import qs.theme
import qs.components
import qs.services
import qs.config
import qs.modules.bar

BarItem {
    available: Weather.fresh
    interactive: Popouts.built.includes(popout)
    implicitWidth: 72
    Glyph { x: 10; anchors.verticalCenter: parent.verticalCenter; width: 18; height: 18; name: Weather.icon }
    Label {
        anchors { right: parent.right; rightMargin: 9; verticalCenter: parent.verticalCenter }
        font { bold: true; pixelSize: 14 }
        text: Weather.degrees + "°"
    }
}
