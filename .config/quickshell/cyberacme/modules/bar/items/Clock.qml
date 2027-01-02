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
    // Wider for seconds, or for 12 hours.
    implicitWidth: 296 + Math.max(0, Math.ceil(hold.advanceWidth - usual.advanceWidth))
    TextMetrics { id: hold; text: time.text.replace(/\d/g, "0"); font: time.font }
    TextMetrics { id: usual; text: "00:00"; font: time.font }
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
            text: Focus.active ? Focus.title + (Focus.paused ? " paused " : " ") + Focus.text : Qt.formatDateTime(Widgets.now, "dddd d MMM yyyy"); color: Theme.ink
        }
        Rectangle { visible: root.event; anchors.verticalCenter: parent.verticalCenter; width: 8; height: 14; color: Theme.ink }
        Label { visible: root.event; x: 16; width: 178 - left.implicitWidth - 8; anchors.verticalCenter: parent.verticalCenter; font { bold: true; pixelSize: 14 } text: Agenda.next?.title ?? ""; color: Theme.ink }
        Label { id: left; visible: root.event; anchors { right: parent.right; verticalCenter: parent.verticalCenter } font.pixelSize: 14; text: Agenda.countdown; color: Theme.ink }
    }
    Label {
        id: time
        anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter; verticalCenterOffset: 2 }
        role: "display"; font.pixelSize: 21
        text: Widgets.time(Widgets.now); color: Theme.ink
    }
}
