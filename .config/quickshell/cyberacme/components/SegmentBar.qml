import QtQuick
import qs.theme
import qs.services

// A level made of segments. With `editable`, drag, click or scroll to change it; listen to moved().
Item {
    id: root
    property real value: 0             // 0 to 1
    property int count: 24
    property real spacing: 3
    property color color: Theme.bone
    property color empty: Theme.dim
    property bool wheel: true
    property bool editable: false
    property real step: 0.05
    signal moved(real value)
    activeFocusOnTab: editable
    function nudge(by) { moved(Math.max(0, Math.min(1, level + by * step))); }
    Keys.onLeftPressed: nudge(-1)
    Keys.onRightPressed: nudge(1)
    Rectangle { anchors { fill: parent; margins: -5 } visible: root.activeFocus && Popouts.keys; color: "transparent"; border { color: Theme.acid; width: 2 } }

    readonly property real level: Math.max(0, Math.min(1, isNaN(value) ? 0 : value))
    readonly property int lit: Math.round(level * count)
    readonly property real pitch: (width + spacing) / count
    implicitWidth: 200; implicitHeight: 18

    Repeater {
        model: root.count
        Rectangle {
            required property int index
            x: Math.round(index * root.pitch); width: Math.max(1, Math.round(root.pitch - root.spacing)); height: root.height
            color: index < root.lit ? root.color : root.empty
        }
    }
    Rectangle {
        visible: root.editable
        x: Math.round(Math.max(0, Math.min(root.width - width, root.level * root.width - width / 2)))
        y: -5; width: 5; height: root.height + 10; color: Theme.acid
    }
    MouseArea {
        anchors { fill: parent; margins: -6 }
        enabled: root.editable; visible: enabled
        function send(x) { root.moved(Math.max(0, Math.min(1, (x - 6) / root.width))); }
        onPressed: mouse => send(mouse.x)
        onPositionChanged: mouse => send(mouse.x)
        // On a page that scrolls, the wheel is for that.
        onWheel: wheel => { if (!root.wheel) wheel.accepted = false; else root.moved(Math.max(0, Math.min(1, root.level + Math.sign(wheel.angleDelta.y) * root.step))); }
    }
}
