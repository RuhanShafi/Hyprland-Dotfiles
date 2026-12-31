import QtQuick
import qs.theme

// A button on a green panel. The chosen one is filled in, and Enter does it.
Rectangle {
    id: root
    property string text: ""
    property bool chosen: false
    signal clicked()
    signal hovered()
    width: name.implicitWidth + (chosen ? hint.implicitWidth + 14 : 0) + 38; height: 50
    color: chosen ? Theme.ink : "transparent"; border { width: 3; color: Theme.ink }
    Label { id: name; x: 19; anchors.verticalCenter: parent.verticalCenter; role: "display"; font.pixelSize: 18; text: root.text; color: root.chosen ? Theme.acid : Theme.ink; elide: Text.ElideNone }
    Label { id: hint; visible: root.chosen; anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter } font.pixelSize: 13; text: "Enter"; color: Theme.acid }
    MouseArea { anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onPositionChanged: root.hovered(); onClicked: root.clicked() }
}
