import QtQuick
import qs.theme
import qs.components
import qs.services
import qs.config
import qs.modules.bar

// Turns orange when the processor is too hot.
BarItem {
    id: root
    readonly property bool hot: SystemStats.degrees >= Config.temperature.critical
    readonly property color front: hot ? Theme.ink : Theme.bone
    available: !isNaN(SystemStats.degrees)
    highlight: !hot
    implicitWidth: 76
    Rectangle { anchors.fill: parent; visible: root.hot; color: Theme.signal }
    Glyph { x: 6; anchors.verticalCenter: parent.verticalCenter; width: 18; height: 18; name: "temperature"; color: root.front }
    Label {
        anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
        font { bold: true; pixelSize: 14 }
        text: Math.round(SystemStats.degrees) + "°C"; color: root.front
    }
}
