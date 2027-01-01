import QtQuick
import qs.theme
import qs.config
import qs.services as S

// A row on a page: a name, a note, and whatever controls it. With `path`, a green square means that
// setting is not at its default, and a click on the square puts it back.
Item {
    id: root
    property string path: ""
    readonly property var entry: path ? S.Settings.entry(path) : null
    readonly property var value: path ? Config.value(path) : null
    property string name: entry?.name ?? ""
    property string note: entry?.note ?? ""
    readonly property bool changed: path !== "" && Config.differing.includes(path)
    function set(next) { S.Settings.set(path, next); }
    width: parent?.width ?? 0; height: 68
    Rectangle { y: parent.height - 1; width: parent.width; height: 1; color: Theme.line }
    Rectangle {
        visible: root.changed; x: -18; y: 16; width: 10; height: 10; color: over.containsMouse ? Theme.bone : Theme.acid
        MouseArea { id: over; anchors { fill: parent; margins: -8 } hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: S.Settings.reset(root.path) }
    }
    Title { y: root.note ? 11 : 22; text: root.name }
    Small { visible: root.note !== ""; y: 39; font.pixelSize: 13; text: root.note }
}
