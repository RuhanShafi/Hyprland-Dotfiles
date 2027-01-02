import QtQuick
import qs.theme
import qs.components
import qs.services
import qs.config
import qs.modules.bar

BarItem {
    id: root
    readonly property color soft: mood === 0 ? Theme.quiet : tone
    implicitWidth: (bar.tight ? 92 : 157) + (Widgets.get("memory", "unit") === "gb" ? 28 : 0)
    Label { x: 9; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 14; text: "Mem"; color: root.soft }
    SegmentBar { visible: !root.bar.tight; x: 41; y: 8; width: 58; height: 14; count: 10; spacing: 2; value: SystemStats.memory; color: root.tone; empty: root.red ? Theme.mix(Theme.signal, Theme.ink, 0.3) : Theme.dim }
    Label {
        anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
        font { bold: true; pixelSize: 14 }
        text: Widgets.memory; color: root.tone
    }
}
