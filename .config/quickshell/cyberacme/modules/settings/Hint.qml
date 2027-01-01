import QtQuick
import qs.theme
import qs.components

// A key and what it does, along the bottom of the settings menu. With `run`, a click does it too.
Item {
    id: root
    property string key: ""
    property string text: ""
    property var run: null
    property bool first: false
    readonly property bool lit: over.containsMouse
    width: cap.width + 10 + label.implicitWidth; height: 28
    opacity: enabled ? 1 : 0.4
    Block { id: cap; width: name.implicitWidth + 20; height: 28; color: root.first || root.lit ? Theme.acid : Theme.bone; bottomRight: 8; Label { id: name; anchors.centerIn: parent; font { bold: true; pixelSize: 13 } color: Theme.ink; text: root.key } }
    Label { id: label; x: cap.width + 10; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 14; elide: Text.ElideNone; color: root.lit ? Theme.acid : Theme.bone; text: root.text }
    MouseArea { id: over; enabled: root.run !== null; visible: enabled; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.run() }
}
