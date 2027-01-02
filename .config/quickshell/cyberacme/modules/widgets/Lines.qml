import QtQuick
import qs.theme
import qs.components
import qs.services

// Where a reading changes colour and turns red: two lines to drag over its whole range. Each can be off, past the end.
Item {
    id: root
    property string widget
    readonly property var warn: Widgets.all[widget]?.warn ?? null
    readonly property real from: warn?.from ?? 0
    readonly property real to: warn?.to ?? 100
    readonly property bool low: warn?.low ?? false      // the dangerous end is the lower one
    readonly property int step: warn?.step ?? 5
    readonly property real hot: Widgets.get(widget, "hot") ?? to
    readonly property real warm: Widgets.get(widget, "warm") ?? to
    readonly property real off: low ? from : to
    readonly property bool warmOn: low ? warm > hot : warm < hot
    readonly property bool hotOn: warn?.hot ? true : hot !== off
    readonly property real now: Widgets.level(widget)
    function at(v) { return (Math.max(from, Math.min(to, v)) - from) / (to - from) * width; }
    visible: warn !== null
    width: parent?.width ?? 0; height: visible ? 128 : 0
    Label { height: 30; verticalAlignment: Text.AlignVCenter; role: "display"; font.pixelSize: 19; text: "Warnings" }
    Label { visible: !isNaN(root.now); anchors.right: parent.right; y: 8; font.pixelSize: 12; color: Theme.mix(Theme.quiet, Theme.bone, 0.3); text: "Now " + Widgets.says(root.widget, root.now) }
    Row {
        id: strip
        y: 38; spacing: 2
        Repeater {
            model: 60
            Rectangle {
                required property int index
                readonly property real v: root.from + (index + 0.5) / 60 * (root.to - root.from)
                width: (root.width - 59 * 2) / 60; height: 36
                color: root.hotOn && (root.low ? v < root.hot : v > root.hot) ? Theme.signal : root.warmOn && (root.low ? v < root.warm : v > root.warm) ? Theme.accent : Theme.bone
                opacity: isNaN(root.now) || v <= root.now ? 1 : 0.4
            }
        }
    }
    component Mark: Item {
        id: mark
        property string key
        property real value
        property bool on
        property color tint
        property string text
        property bool after: true      // the words are to the right of the line
        property bool under: false     // and a row further down
        x: root.at(value); activeFocusOnTab: true
        Keys.onLeftPressed: root.put(key, value - root.step)
        Keys.onRightPressed: root.put(key, value + root.step)
        Rectangle { x: -2; y: 34; width: 5; height: mark.under ? 68 : 48; color: mark.activeFocus && Popouts.keys ? Theme.acid : Theme.bone }
        Row {
            x: mark.after ? 8 : -width - 6; y: mark.under ? 100 : 80; spacing: 7
            Label { role: "display"; font.pixelSize: 17; elide: Text.ElideNone; color: mark.on ? mark.tint : Theme.quiet; text: mark.text }
            Label { y: 4; font.pixelSize: 12; elide: Text.ElideNone; color: Theme.quiet; text: mark.on ? Widgets.says(root.widget, mark.value) : "off" }
        }
    }
    // Red's words go to the other side, and down a row, where there is no room for them at the end.
    readonly property bool tight: low ? at(hot) < 90 : at(hot) > width - 90
    // The warning is on the safe side of red, so their words never meet.
    Mark { key: "warm"; value: root.warmOn ? root.warm : root.hot; on: root.warmOn; tint: Theme.accent; text: "Warning"; after: root.low }
    Mark { key: "hot"; value: root.hot; on: root.hotOn; tint: Theme.signal; text: "Red"; after: root.low === root.tight; under: root.tight }
    function put(key, v) {
        v = Math.max(from, Math.min(to, Math.round(v / step) * step));
        if (key === "hot") {
            v = Math.max(warn.least ?? from, Math.min(warn.most ?? to, v));
            // Takes the warning along rather than crossing it.
            if (warmOn && (low ? v >= warm : v <= warm)) Widgets.set(widget, "warm", off);
            Widgets.set(widget, "hot", v);
        } else Widgets.set(widget, "warm", (low ? v <= hot : v >= hot) ? off : v);
    }
    MouseArea {
        y: 30; width: parent.width; height: 76; cursorShape: Qt.SizeHorCursor; preventStealing: true
        property string held: ""
        property real start: 0
        onPressed: mouse => {
            start = mouse.x;
            const a = Math.abs(mouse.x - root.at(root.warm)), b = Math.abs(mouse.x - root.at(root.hot));
            // Together, the way you pull says which one you mean.
            held = !root.warmOn && b < 24 ? "" : root.warmOn && a < b ? "warm" : !root.warmOn && (root.low ? mouse.x > root.at(root.hot) : mouse.x < root.at(root.hot)) ? "warm" : "hot";
            if (held && Math.min(a, b) > 24) move(mouse.x);
        }
        onPositionChanged: mouse => {
            if (held === "" && Math.abs(mouse.x - start) > 4) held = (mouse.x > start) === root.low ? "warm" : "hot";
            if (held !== "") move(mouse.x);
        }
        function move(x) { root.put(held, root.from + x / width * (root.to - root.from)); }
    }
}
