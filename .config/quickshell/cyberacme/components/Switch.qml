import QtQuick
import qs.theme
import qs.services

Rectangle {
    id: root
    property bool on: false
    signal toggled(bool on)
    implicitWidth: 52; implicitHeight: 26
    color: on ? Theme.acid : Theme.dim
    opacity: enabled ? 1 : 0.5
    activeFocusOnTab: true
    border { color: Theme.bone; width: activeFocus && Popouts.keys ? 2 : 0 }
    Behavior on color { ColorAnimation { duration: Theme.quick } }
    function flip() { root.toggled(!root.on); }
    Keys.onSpacePressed: flip()
    Keys.onReturnPressed: flip()

    Rectangle {
        y: 4; width: 18; height: 18; x: root.on ? root.width - 22 : 4
        color: root.on ? Theme.ink : Theme.steel
        Behavior on x { NumberAnimation { duration: Theme.quick } }
    }
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.flip() }
}
