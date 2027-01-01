import QtQuick
import qs.theme
import qs.config
import qs.components
import qs.services

// What is playing, with its cover and buttons.
Item {
    id: root
    property var by                    // the piece it is in, for its colours
    property var from                  // Lock or Standby
    property bool keys: false          // its buttons can be reached with Tab
    Picture {
        id: art
        width: 150; height: 150; source: root.from.cover; detail: Qt.size(400, 400); cell: 4; live: 0.08
        effect: root.from.effects && Media.coverEffect; opacity: Media.playing ? 1 : 0.55
        Behavior on opacity { NumberAnimation { duration: Theme.quick } }
    }
    Rectangle { visible: !art.ready; width: 150; height: 150; color: Theme.tile; Glyph { anchors.centerIn: parent; width: 48; height: 48; name: "music" } }
    Label { x: 170; y: -2; width: 310; role: "display"; color: root.by.front; font.pixelSize: 22; text: Media.title || "Nothing playing" }
    Label { x: 170; y: 29; width: 310; color: root.by.soft; font.pixelSize: 16; text: Media.artist }
    SegmentBar {
        id: line
        readonly property bool seeks: (Media.player?.canSeek ?? false) && (Media.player?.positionSupported ?? false)
        x: 170; y: 62; width: 310; height: 12; count: 44; visible: Media.length > 0
        value: Media.progress; color: root.from.music; empty: root.by.faint
        MouseArea { anchors { fill: parent; margins: -8 } enabled: line.seeks; cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor; onClicked: mouse => Media.player.position = Math.max(0, Math.min(1, (mouse.x - 8) / line.width)) * Media.length }
    }
    Row {
        x: 170; y: 92; spacing: 6
        component Key: Press { height: 58; width: 62; activeFocusOnTab: root.keys && enabled }
        Key { icon: "previous"; enabled: Media.player?.canGoPrevious ?? false; onPressed: Media.skip(-1) }
        Key { width: 84; icon: Media.playing ? "pause" : "play"; selected: true; enabled: Media.player?.canTogglePlaying ?? false; onPressed: Media.toggle() }
        Key { icon: "next"; enabled: Media.player?.canGoNext ?? false; onPressed: Media.skip(1) }
    }
    Column {
        visible: Media.present; anchors.right: parent.right; y: 98; spacing: 6
        Label { anchors.right: parent.right; color: root.by.front; font { pixelSize: 17; bold: true } text: Media.time(Media.position) }
        Label { visible: Media.length > 0; anchors.right: parent.right; color: root.by.soft; font.pixelSize: 15; text: Media.time(Media.length) }
    }
}
