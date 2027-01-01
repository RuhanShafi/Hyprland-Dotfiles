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
    Block { anchors.fill: parent; color: Theme.bone; bottomLeft: 18; flipY: root.far }
    // The date, a timer, or what is about to start.
    readonly property bool event: !Focus.running && Agenda.near
    onEventChanged: words.again()
    Build {
        id: words
        x: 24; width: 194; height: root.height; cell: 4; from: Qt.vector2d(0, -1)
        Label {
            visible: !root.event
            anchors.verticalCenter: parent.verticalCenter; font { bold: true; pixelSize: 14 }
            text: Focus.active ? Focus.title + (Focus.paused ? " paused " : " ") + Focus.text : Qt.formatDateTime(clock.date, "dddd d MMM yyyy"); color: Theme.ink
        }
        Rectangle { visible: root.event; anchors.verticalCenter: parent.verticalCenter; width: 8; height: 14; color: Theme.ink }
        Label { visible: root.event; x: 16; width: 178 - left.implicitWidth - 8; anchors.verticalCenter: parent.verticalCenter; font { bold: true; pixelSize: 14 } text: Agenda.next?.title ?? ""; color: Theme.ink }
        Label { id: left; visible: root.event; anchors { right: parent.right; verticalCenter: parent.verticalCenter } font.pixelSize: 14; text: Agenda.countdown; color: Theme.ink }
    }
    Label {
        anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter; verticalCenterOffset: 2 }
        role: "display"; font.pixelSize: 21
        text: Qt.formatDateTime(clock.date, "HH:mm"); color: Theme.ink
    }
}
