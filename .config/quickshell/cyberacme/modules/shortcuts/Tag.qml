import QtQuick
import qs.theme
import qs.components

// One shortcut's name, drawn in the style of the keys to hold with it.
Rectangle {
    id: root
    property int mods: 0
    property string text
    property bool lit: false
    // Filled or outlined as well as coloured, because two wallpaper colours can look alike.
    readonly property var style: ({
        64: [Theme.bone, true], 65: [Theme.accent, true], 68: [Theme.bone, false], 72: [Theme.accent, false],
        12: [Theme.steel, true], 4: [Theme.steel, false], 5: [Theme.music, false], 0: [Theme.mix(Theme.tile, Theme.bone, 0.16), true]
    })[mods] ?? [Theme.music, true]
    height: 24
    color: lit ? Theme.acid : style[1] ? style[0] : Theme.ink
    border { width: style[1] || lit ? 0 : 2; color: style[0] }
    Label {
        anchors { fill: parent; leftMargin: 4; rightMargin: 1 }
        verticalAlignment: Text.AlignVCenter; font { pixelSize: 13; bold: true }
        text: root.text; color: root.lit || root.style[1] ? Theme.on(root.color) : root.style[0]
    }
}
