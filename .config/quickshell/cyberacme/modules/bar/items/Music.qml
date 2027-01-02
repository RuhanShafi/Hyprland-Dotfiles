import QtQuick
import qs.theme
import qs.components
import qs.services
import qs.config
import qs.modules.bar

// What is playing. The block itself is the progress bar.
BarItem {
    id: root
    available: Media.present
    highlight: false
    implicitWidth: bar.tight ? 300 : Widgets.get("music", "length")
    readonly property string title: Media.title || (preview ? "Nothing playing" : "")
    readonly property string artist: Widgets.get("music", "artist") ? Media.artist : ""

    // Natural widths, so a shortened title cannot affect its own size.
    TextMetrics { id: titleSize; text: root.title; font { family: Theme.display; bold: true; pixelSize: Theme.normal } }
    TextMetrics { id: artistSize; text: root.artist; font { family: Theme.mono; pixelSize: 14 } }

    component Words: Item {
        id: words
        property color front
        property color soft
        width: root.width - 8; height: root.height
        Glyph { x: 9; anchors.verticalCenter: parent.verticalCenter; width: 18; height: 18; name: Media.playing ? "pause" : "play"; color: words.front }
        Label {
            id: title
            x: 36; anchors { verticalCenter: parent.verticalCenter; verticalCenterOffset: 1 }
            width: Math.min(Math.ceil(titleSize.advanceWidth) + 2, root.artist === "" ? words.space : Math.max(words.space - Math.ceil(artistSize.advanceWidth) - 16, words.space * 0.6))
            role: "display"; text: root.title; color: words.front
        }
        Label {
            id: artist
            x: title.x + title.width + 14; anchors.verticalCenter: parent.verticalCenter
            width: Math.max(0, words.space - title.width - 14)
            font.pixelSize: 14; text: root.artist; color: words.soft
        }
        readonly property real space: width - 34 - 56 - 36 - 12
        Label {
            id: time
            anchors { right: parent.right; rightMargin: 34; verticalCenter: parent.verticalCenter }
            font { bold: true; pixelSize: 14 }
            text: Media.time(Media.position); color: words.front
        }
    }
    Item {
        x: 5; width: root.width - 8; height: root.height
        Block { anchors.fill: parent; color: root.hovered ? Theme.line : Theme.tile; bottomRight: 22; flipY: root.far }
        Words { front: Theme.bone; soft: Theme.quiet }
        // The played part, with the text over it in dark.
        Item {
            width: Widgets.get("music", "fill") ? Math.round(parent.width * Media.progress) : 0; height: parent.height; clip: true
            Block { width: root.width - 8; height: root.height; color: Media.playing ? Theme.music : Theme.quiet; bottomRight: 22; flipY: root.far }
            Words { front: Theme.ink; soft: Theme.ink }
        }
    }
}
