import QtQuick
import Quickshell
import qs.theme
import qs.components
import qs.services
import qs.modules.bar

BarItem {
    id: root
    readonly property color front: mood === 2 ? Theme.ink : Power.charging ? Theme.acid : mood === 1 ? Theme.accent : Theme.bone
    available: Power.present
    implicitHeight: 104
    ownAlarm: true
    Rectangle { width: 48; height: 98; color: Theme.signal; visible: root.mood === 2 }
    BatteryCell {
        x: 8; y: 8; width: 32; height: 58; upright: true; count: 8; level: Power.level
        color: root.front; empty: root.mood === 2 ? Theme.mix(Theme.signal, Theme.ink, 0.25) : Theme.dim
    }
    Label { anchors.horizontalCenter: parent.horizontalCenter; y: 71; font.bold: true; color: root.front; text: Power.percent + "%" }
}
