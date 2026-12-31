import QtQuick
import qs.theme

// What you type, as a heading, with the rest of the best match greyed in after it. The page takes the keys.
Block {
    id: root
    property string typed: ""
    property string hint: ""
    property string rest: ""           // left out when it does not fit
    property int size: 76
    property real room: 740            // widest it may get
    width: typed === "" ? Math.min(room, after.implicitWidth + 98) : Math.min(room, words.implicitWidth + 100 + (tail.visible ? tail.implicitWidth + 8 : 0)); height: Math.round(size * 1.47)
    color: Theme.ink
    Item {
        x: 44; y: Math.round(root.size * 0.32); width: parent.width - 76; height: root.size
        Item {
            id: hold
            width: Math.min(words.implicitWidth, root.room - 96); height: parent.height; clip: true
            Label { id: words; anchors.right: parent.right; role: "display"; font.pixelSize: root.size; text: root.typed; elide: Text.ElideNone }
        }
        Rectangle { id: cursor; x: hold.width + (root.typed ? 6 : 0); y: root.size * 0.05; width: 13; height: root.size * 0.78; color: Theme.acid }
        Label { id: tail; visible: root.typed !== "" && root.rest !== "" && words.implicitWidth + implicitWidth + 110 < root.room; x: cursor.x + 22; role: "display"; font.pixelSize: root.size; text: root.rest; color: after.color; elide: Text.ElideNone }
        Label { id: after; visible: root.typed === ""; x: 22; role: "display"; font.pixelSize: root.size; text: root.hint; color: Theme.mix(Theme.dim, Theme.bone, 0.25); elide: Text.ElideNone }
    }
}
