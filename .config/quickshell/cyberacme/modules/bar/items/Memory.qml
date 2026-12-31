import QtQuick
import qs.theme
import qs.components
import qs.services
import qs.config
import qs.modules.bar

BarItem {
    id: root
    implicitWidth: bar.tight ? 92 : 157
    Label { x: 9; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 14; text: "Mem"; color: Theme.quiet }
    SegmentBar { visible: !root.bar.tight; x: 41; y: 8; width: 58; height: 14; count: 10; spacing: 2; value: SystemStats.memory }
    Label {
        anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
        font { bold: true; pixelSize: 14 }
        text: Math.round(SystemStats.memory * 100) + "%"
    }
}
