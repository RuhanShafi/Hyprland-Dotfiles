import Quickshell
import QtQuick
import qs.theme
import qs.components
import qs.services
import qs.config
import qs.modules.bar

BarItem {
    id: root
    highlight: false
    interactive: Popouts.built.includes(popout)
    implicitWidth: 296
    SystemClock { id: clock; precision: SystemClock.Minutes }
    Block { anchors.fill: parent; color: Theme.bone; bottomLeft: 18 }
    Label {
        x: 24; anchors.verticalCenter: parent.verticalCenter
        font { bold: true; pixelSize: 14 }
        text: Countdown.running ? "Timer " + Countdown.text : Qt.formatDateTime(clock.date, "dddd d MMM yyyy"); color: Theme.ink
    }
    Label {
        anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter; verticalCenterOffset: 2 }
        role: "display"; font.pixelSize: 21
        text: Qt.formatDateTime(clock.date, "HH:mm"); color: Theme.ink
    }
}
