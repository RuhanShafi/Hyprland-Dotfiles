import QtQuick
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
    readonly property real end: 100 + dots.width // where the last character is

    component Corner: Item {
        property bool flip: false
        width: 34; height: 34; rotation: flip ? 180 : 0
        Rectangle { width: 34; height: 5; color: root.accent }
        Rectangle { width: 5; height: 34; color: root.accent }
    }
    Corner {}
    Corner { anchors { right: parent.right; bottom: parent.bottom } flip: true }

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
        Connections { target: Lock; function onRefused() { if (Lock.effects) shake.restart(); } }
        Block {
            anchors.fill: parent; bottomLeft: 0; topRight: 24
            color: root.open ? Theme.acid : Caps.on && !root.wrong ? Theme.mix(Theme.bone, Theme.signal, 0.22) : Theme.bone
        }
        Rectangle { width: 68; height: 68; color: root.accent }
        Glyph { x: 21; y: 20; width: 26; height: 28; name: "lock"; color: Theme.ink }
        Row {
            id: dots
            visible: Lock.typed !== ""
            anchors.verticalCenter: parent.verticalCenter
            // Long ones keep their end in view.
            x: 92; spacing: 12
            Repeater { model: Math.min(16, Lock.typed.length); Rectangle { width: 18; height: 18; color: Lock.state === "checking" ? Theme.steel : Theme.ink } }
        }
        Label {
            x: 92; anchors.verticalCenter: parent.verticalCenter
            visible: Lock.typed === ""
            text: root.open ? "Unlocked" : root.wrong ? Lock.problem : "Password"
            font.pixelSize: 19; font.bold: root.open || root.wrong; color: root.open || root.wrong ? Theme.ink : "#50585C"
        }
        Label {
            anchors { right: parent.right; rightMargin: 38; verticalCenter: parent.verticalCenter }
            visible: !root.open && Lock.typed.length < 9
            text: Lock.state === "checking" ? "Checking" : root.wrong ? "Try again" : "Enter to unlock"
            color: "#50585C"
        }
    }
    Build {
        x: 76; y: -34; width: caps.implicitWidth + 28; height: 30; shown: Caps.on; from: Qt.vector2d(0, 1)
        Rectangle { anchors.fill: parent; color: Theme.signal }
        Label { id: caps; anchors.centerIn: parent; text: "Caps Lock is on"; font.bold: true; color: Theme.ink }
    }
}
