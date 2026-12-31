import QtQuick
import qs.theme

// Shows what is being typed. The page itself takes the keys.
Rectangle {
    id: root
    property string text: ""
    property string hint: ""
    height: 52; color: Theme.bone
    Rectangle { width: 52; height: parent.height; color: root.text ? Theme.acid : Theme.accent; Glyph { anchors.centerIn: parent; width: 24; height: 24; name: "search"; color: Theme.ink } }
    Label { id: words; x: 70; width: Math.min(implicitWidth, root.width - 90); elide: Text.ElideLeft; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 17; text: root.text || root.hint; color: root.text ? Theme.ink : Theme.mix(Theme.ink, Theme.bone, 0.35) }
    Rectangle { x: words.x + words.width + 3; anchors.verticalCenter: parent.verticalCenter; visible: root.text !== ""; width: 9; height: 20; color: Theme.ink }
}
