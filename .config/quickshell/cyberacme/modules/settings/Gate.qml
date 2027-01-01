import QtQuick
import qs.theme
import qs.components

// What the password's place looks like. The real one belongs to the lock screen and checks passwords.
Item {
    id: root
    property bool turned: false
    property bool wrong: false
    property int typed: 0
    readonly property real end: (turned ? 42 : 100) + typed * 30
    Block {
        x: 8; y: 8; width: 600; height: 68; color: Theme.bone; topRight: 24; flipX: root.turned
        Rectangle { x: root.turned ? 532 : 0; width: 68; height: 68; color: root.wrong ? Theme.signal : Theme.acid; Glyph { x: 21; y: 20; width: 26; height: 28; name: "lock"; color: Theme.ink } }
        Row { x: root.turned ? 34 : 92; anchors.verticalCenter: parent.verticalCenter; spacing: 12; Repeater { model: root.typed; Rectangle { width: 18; height: 18; color: Theme.ink } } }
        Label { visible: root.typed === 0; x: root.turned ? 34 : 92; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 19; text: root.wrong ? "Wrong password" : "Password"; font.bold: root.wrong; color: root.wrong ? Theme.ink : "#50585C" }
    }
}
