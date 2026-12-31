import QtQuick
import Quickshell
import qs.theme
import qs.components
import qs.services
import qs.modules.bar

BarItem {
    id: root
    readonly property color front: Audio.muted || !Audio.ready ? Theme.quiet : Theme.bone
    implicitHeight: 54
    onSecondary: Audio.toggleMute()
    onScrolled: by => Audio.step(by)
    Glyph { x: 3; y: 8; width: 19; height: 19; name: Audio.muted ? "volume-muted" : "volume"; color: root.front }
    Label {
        anchors { right: parent.right; rightMargin: 3 }
        y: Audio.percent > 99 ? 10 : 9
        font { bold: true; pixelSize: Audio.percent > 99 ? 12 : 14 }
        color: root.front; text: Audio.ready ? Audio.percent : "-"
    }
    SegmentBar { x: 5; y: 33; width: 39; height: 14; count: 10; spacing: 1; value: Audio.percent / 100; color: root.front; empty: Theme.dim }
}
