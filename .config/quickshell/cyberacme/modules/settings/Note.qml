import QtQuick
import qs.theme
import qs.components

// What a notification looks like.
Block {
    width: 420; height: 124; color: Theme.ink; outline: Theme.accent; outlineWidth: 2; bottomRight: 20
    Rectangle { x: 18; y: 18; width: 44; height: 44; color: Theme.accent; Glyph { anchors.centerIn: parent; width: 26; height: 26; name: "app-claude"; color: Theme.ink } }
    Title { x: 78; y: 20; font.pixelSize: 18; text: "Claude" }
    Small { x: 78; y: 46; color: Theme.bone; text: "Your reply is ready" }
    Small { anchors { right: parent.right; rightMargin: 18 } y: 21; text: "Now" }
    Row {
        x: 78; y: 76; spacing: 8
        Repeater { model: ["Open", "Later"]; Rectangle { required property string modelData; required property int index; width: 74; height: 32; color: index === 0 ? Theme.bone : Theme.tile; Label { anchors.centerIn: parent; font { bold: true; pixelSize: 13 } text: parent.modelData; color: parent.index === 0 ? Theme.ink : Theme.bone } } }
    }
}
