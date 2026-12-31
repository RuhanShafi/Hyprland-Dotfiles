import QtQuick
import Quickshell
import qs.theme
import qs.components
import qs.services
import qs.modules.bar

BarItem {
    id: root
    readonly property color front: Power.critical ? Theme.ink : Power.charging ? Theme.acid : Theme.bone
    available: Power.present
    implicitHeight: 104
    onSecondary: Quickshell.execDetached(["wlogout"])
    Rectangle { width: 48; height: 98; color: Theme.signal; visible: Power.critical }
    BatteryCell {
        x: 8; y: 8; width: 32; height: 58; upright: true; count: 8; level: Power.level
        color: root.front; empty: Power.critical ? Theme.mix(Theme.signal, Theme.ink, 0.25) : Theme.dim
    }
    Label { anchors.horizontalCenter: parent.horizontalCenter; y: 71; font.bold: true; color: root.front; text: Power.percent + "%" }
}
