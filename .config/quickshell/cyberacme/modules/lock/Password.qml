import QtQuick
import qs.config
import qs.theme
import qs.components
import qs.services

// Where the password goes, and what became of it.
Item {
    id: root
    width: 616; height: 84
    readonly property bool wrong: Lock.state === "wrong"
    readonly property bool open: Lock.state === "open"
    readonly property color accent: wrong ? Theme.signal : Theme.acid
    property bool turned: false        // the lock on the right, when the bar is
    readonly property real end: (turned ? 42 : 100) + dots.width // where the last character is

    component Corner: Item {
        width: 34; height: 34
        Rectangle { width: 34; height: 5; color: root.accent }
        Rectangle { width: 5; height: 34; color: root.accent }
    }
    Corner { x: root.turned ? root.width - width : 0; rotation: root.turned ? 90 : 0 }
    Corner { x: root.turned ? 0 : root.width - width; y: root.height - height; rotation: root.turned ? 270 : 180 }

    Item {
        id: box
        x: 8; y: 8; width: 600; height: 68
        SequentialAnimation {
            id: shake
            loops: 4
            NumberAnimation { target: box; property: "x"; to: 20; duration: 35 }
            NumberAnimation { target: box; property: "x"; to: -4; duration: 35 }
            onStopped: box.x = 8
        }
        Connections { target: Lock; function onRefused() { if (Lock.effects && Config.lock.shake) shake.restart(); } }
        Block {
            anchors.fill: parent; topRight: 24; flipX: root.turned
            color: root.open ? Theme.acid : Caps.on && !root.wrong ? Theme.mix(Theme.bone, Theme.signal, 0.22) : Theme.bone
        }
        Rectangle { x: root.turned ? 532 : 0; width: 68; height: 68; color: root.accent }
        Glyph { x: root.turned ? 553 : 21; y: 20; width: 26; height: 28; name: "lock"; color: Theme.ink }
        Row {
            id: dots
            visible: Lock.typed !== ""
            anchors.verticalCenter: parent.verticalCenter
            // Long ones keep their end in view.
            x: root.turned ? 34 : 92; spacing: 12
            Repeater { model: Math.min(16, Lock.typed.length); Rectangle { width: 18; height: 18; color: Lock.state === "checking" ? Theme.steel : Theme.ink } }
        }
        Label {
            x: root.turned ? 34 : 92; anchors.verticalCenter: parent.verticalCenter
            visible: Lock.typed === ""
            text: root.open ? "Unlocked" : root.wrong ? Lock.problem : "Password"
            font.pixelSize: 19; font.bold: root.open || root.wrong; color: root.open || root.wrong ? Theme.ink : "#50585C"
        }
        Label {
            anchors { right: parent.right; rightMargin: root.turned ? 92 : 38; verticalCenter: parent.verticalCenter }
            visible: !root.open && Lock.typed.length < 9
            text: Lock.state === "checking" ? "Checking" : root.wrong ? "Try again" : "Enter to unlock"
            color: "#50585C"
        }
    }
    Build {
        x: root.turned ? 42 : 76; y: -34; width: caps.implicitWidth + 28; height: 30; shown: Caps.on; from: Qt.vector2d(0, 1)
        Rectangle { anchors.fill: parent; color: Theme.signal }
        Label { id: caps; anchors.centerIn: parent; text: "Caps Lock is on"; font.bold: true; color: Theme.ink }
    }
}
