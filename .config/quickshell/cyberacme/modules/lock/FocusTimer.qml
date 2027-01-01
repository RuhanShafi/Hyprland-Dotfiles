import QtQuick
import qs.theme
import qs.components
import qs.services

// The focus timer in big digits. They break apart when the time is up.
Item {
    id: root
    property var by
    property var from
    property bool keys: false
    Label { color: root.by.soft; font.pixelSize: 16; text: Focus.title + (Focus.over ? " over" : Focus.paused ? ", paused" : "") }
    component Big: Build {
        id: big
        property alias text: words.text
        y: 20; width: 300; height: 100; cell: 5; from: Qt.vector2d(0, shown ? 1 : -1); enter: 700; leave: 900
        Text { id: words; renderType: Text.CurveRendering; y: 92 - baselineOffset; font { family: Theme.display; bold: true; pixelSize: 96; letterSpacing: -2 } color: root.by.front }
    }
    Big { id: digits; shown: !Focus.over; text: Focus.over ? "00:00" : Focus.text }
    Big { shown: Focus.over; text: "Done" }
    // A block for each minute.
    SegmentBar {
        y: 134; width: 480; height: 16
        count: Math.max(5, Math.min(60, Math.round(Focus.whole / 60000))); value: Focus.left / Focus.whole
        color: Focus.kind === "break" ? root.from.music : root.from.accent; empty: root.by.faint
    }
    component Key: Press { height: 46; activeFocusOnTab: root.keys && enabled }
    Key { x: 320; y: 16; width: 160; height: 52; size: 16; selected: !Focus.running; text: Focus.over ? (Focus.other === "timer" ? "Again" : Focus.other === "break" ? "Take a break" : "Focus again") : Focus.running ? "Pause" : Focus.paused ? "Go on" : "Start"; onPressed: Focus.toggle() }
    Key { x: 320; y: 74; width: 77; text: "+5 min"; onPressed: Focus.more(5) }
    Key { x: 403; y: 74; width: 77; text: "Reset"; enabled: Focus.changed; onPressed: Focus.reset() }
}
