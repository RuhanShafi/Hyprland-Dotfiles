import QtQuick
import qs.theme
import qs.services as S

// A colour to choose. The chosen one has a cut in its corner.
Rectangle {
    id: root
    property bool selected: false
    signal pressed()
    width: 48; height: 48
    border { width: Theme.contrast(color, Theme.ink) < 1.3 ? 1 : 0; color: Theme.line }
    activeFocusOnTab: enabled
    Keys.onReturnPressed: pressed()
    Keys.onSpacePressed: pressed()
    Rectangle { visible: root.selected; anchors { right: parent.right; bottom: parent.bottom } width: 16; height: 16; color: Theme.on(root.color) }
    Rectangle { anchors { fill: parent; margins: -4 } visible: over.containsMouse || root.selected || root.activeFocus && S.Popouts.keys; color: "transparent"; border { width: 2; color: root.selected ? Theme.acid : Theme.bone } }
    MouseArea { id: over; anchors.fill: parent; enabled: root.enabled; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.pressed() }
}
