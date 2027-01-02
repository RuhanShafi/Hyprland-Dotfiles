import QtQuick
import qs.theme
import qs.components
import qs.services
import qs.config
import qs.modules.bar

BarItem {
    id: root
    readonly property color soft: mood === 0 ? Theme.quiet : tone
    implicitWidth: bar.tight ? 92 : 147
    Label { x: 16; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 14; text: "CPU"; color: root.soft }
    History { visible: !root.bar.tight; x: 48; y: 6; width: 48; height: 19; count: 12; color: root.tone; values: SystemStats.cpuHistory }
    Label {
        anchors { right: parent.right; rightMargin: 9; verticalCenter: parent.verticalCenter }
        font { bold: true; pixelSize: 14 }
        text: Math.round(SystemStats.cpu * 100) + "%"; color: root.tone
    }
}
