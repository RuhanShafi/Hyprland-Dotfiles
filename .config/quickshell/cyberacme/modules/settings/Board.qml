import QtQuick
import qs.theme
import qs.components
import qs.services as S

// The keyboard of the shortcuts page, small. A key that does something is light, with a square for each shortcut on it.
Item {
    id: root
    property bool bare: false          // no names, for when it is very small
    readonly property real gap: Math.max(2, width / 240)
    readonly property real each: (width + gap) / 15
    readonly property real tall: (height + gap) / S.Shortcuts.rows.length
    Repeater {
        model: S.Shortcuts.rows
        Item {
            id: line
            required property var modelData
            required property int index
            y: index * root.tall
            // The rows are not all as long as each other, so each fills the width.
            readonly property real fit: 15 / modelData.reduce((sum, k) => sum + (k[2] ?? 1), 0)
            Repeater {
                model: line.modelData
                Rectangle {
                    id: cap
                    required property var modelData
                    required property int index
                    readonly property string mark: modelData[1]
                    readonly property int count: S.Shortcuts.all.filter(s => s.key === modelData[0]).length
                    readonly property color front: count > 0 ? Theme.bone : Theme.dim
                    x: line.modelData.slice(0, index).reduce((sum, k) => sum + (k[2] ?? 1), 0) * line.fit * root.each
                    width: (modelData[2] ?? 1) * line.fit * root.each - root.gap; height: root.tall - root.gap
                    color: count > 0 ? (root.bare ? Theme.accent : Theme.tile) : Theme.ink
                    border { width: count > 0 ? 0 : 1; color: Theme.line }
                    Title { visible: !root.bare && !cap.mark.startsWith("@"); x: 10; y: 6; font.pixelSize: cap.mark.length > 1 ? 15 : 22; text: cap.mark; color: cap.front }
                    Glyph { visible: !root.bare && cap.mark.startsWith("@"); x: 10; y: 9; width: 22; height: 22; name: visible ? cap.mark.slice(1) : "close"; color: cap.front }
                    Row { visible: !root.bare; x: 10; anchors { bottom: parent.bottom; bottomMargin: 9 } spacing: 4; Repeater { model: cap.count; Rectangle { width: 8; height: 8; color: Theme.acid } } }
                }
            }
        }
    }
}
