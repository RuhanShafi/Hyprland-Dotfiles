import QtQuick
import qs.theme
import qs.components
import qs.services as S

// Any colour: three strips of blocks to drag along, or its code. Listen to moved().
Item {
    id: root
    property color value: "#FFFFFF"
    property string name: ""
    signal moved(string code)
    height: 232
    // Kept here, as black and grey have no hue to go back to.
    property real hue: 0
    property real full: 0
    property real light: 1
    readonly property string now: code(Qt.hsva(hue, full, light, 1))
    function code(c) { return "#" + c.toString().slice(-6).toUpperCase(); }
    function take() {
        if (code(value) === now) return;
        if (value.hsvHue >= 0) hue = value.hsvHue;
        full = value.hsvSaturation; light = value.hsvValue;
    }
    onValueChanged: take()
    Component.onCompleted: take()
    function put(part, share) {
        share = Math.max(0, Math.min(1, share));
        if (part === 0) hue = Math.min(0.999, share); else if (part === 1) full = share; else light = share;
        moved(now);
    }

    Rectangle {
        width: 176; height: 232; color: root.value; border { width: 1; color: Theme.line }
        Title { x: 14; y: 14; width: 148; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 12; font.pixelSize: 24; text: root.name; color: Theme.on(root.value) }
        Rectangle {
            x: 14; y: 184; width: 148; height: 34; color: Theme.ink; border { width: typed.activeFocus ? 2 : 0; color: Theme.acid }
            TextInput {
                id: typed
                anchors { fill: parent; leftMargin: 10; rightMargin: 6 }
                verticalAlignment: TextInput.AlignVCenter; clip: true; maximumLength: 7; activeFocusOnTab: true; selectByMouse: true
                font { family: Theme.mono; pixelSize: 16; bold: true; capitalization: Font.AllUppercase }
                color: clean(text) === "" ? Theme.signal : Theme.bone; selectionColor: Theme.acid; selectedTextColor: Theme.ink
                text: root.code(root.value)
                function clean(t) { const m = t.trim().replace(/^#?/, "#"); return Schemes.valid(m) ? m.toUpperCase() : ""; }
                function back() { text = Qt.binding(() => root.code(root.value)); }
                function keep() { const next = clean(text); if (next !== "" && next !== root.code(root.value)) root.moved(next); back(); }
                onActiveFocusChanged: if (activeFocus) selectAll(); else keep()
                onAccepted: { keep(); focus = false; }
                Keys.onEscapePressed: { back(); focus = false; }
            }
        }
    }
    Repeater {
        model: ["Hue", "Strength", "Lightness"]
        Item {
            id: strip
            required property int index
            required property string modelData
            readonly property int blocks: 36
            readonly property real share: [root.hue, root.full, root.light][index]
            readonly property real pitch: width / blocks
            function tone(s) { return index === 0 ? Qt.hsva(Math.min(0.999, s), 1, 1, 1) : index === 1 ? Qt.hsva(root.hue, s, Math.max(0.35, root.light), 1) : Qt.hsva(root.hue, root.full, s, 1); }
            x: 200; y: index * 80; width: root.width - 200; height: 72
            activeFocusOnTab: true
            Keys.onLeftPressed: root.put(index, share - 0.02)
            Keys.onRightPressed: root.put(index, share + 0.02)
            Small { font.pixelSize: 13; text: strip.modelData }
            Small { anchors.right: parent.right; font.pixelSize: 13; color: Theme.bone; text: strip.index === 0 ? Math.round(strip.share * 360) + "\u00b0" : Math.round(strip.share * 100) + "%" }
            Repeater { model: strip.blocks; Rectangle { required property int index; x: Math.round(index * strip.pitch); y: 24; width: Math.round(strip.pitch) - 1; height: 40; color: strip.tone((index + 0.5) / strip.blocks) } }
            Rectangle { x: Math.round(strip.share * (strip.width - 7)) - 2; y: 17; width: 11; height: 54; color: Theme.ink; Rectangle { x: 3; y: 3; width: 5; height: 48; color: Theme.acid } }
            Rectangle { anchors { fill: parent; margins: -5 } visible: strip.activeFocus && S.Popouts.keys; color: "transparent"; border { width: 2; color: Theme.acid } }
            MouseArea {
                y: 20; width: parent.width; height: 48; cursorShape: Qt.PointingHandCursor; preventStealing: true
                onPressed: mouse => root.put(strip.index, mouse.x / width)
                onPositionChanged: mouse => root.put(strip.index, mouse.x / width)
                onWheel: wheel => root.put(strip.index, strip.share + Math.sign(wheel.angleDelta.y) * 0.02)
            }
        }
    }
}
