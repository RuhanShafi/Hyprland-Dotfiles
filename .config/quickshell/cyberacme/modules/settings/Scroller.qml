import QtQuick
import qs.theme
import qs.config
import qs.services as S

// What an open page sits in. It scrolls when the page is longer than there is room for: with the wheel, the bar
// beside it, or by going through the controls.
Item {
    id: root
    property real k: 1                 // how large the page is drawn
    property bool open: true
    property Item page                 // the Loader with the page
    default property alias content: paper.data
    readonly property real most: Math.max(0, page.height * k - height)
    // Pages that fit but for a few pixels have nothing down there.
    readonly property bool scrolls: most > 4
    property real at: 0
    Binding { target: S.Settings; property: "scrolls"; value: root.scrolls; when: root.open }
    onMostChanged: at = Math.min(at, most)
    function begin(y) { glide.stop(); at = Math.max(0, Math.min(most, y * k)); }
    function to(y) { glide.stop(); glide.to = Math.max(0, Math.min(most, y)); glide.start(); }
    function by(d) { glide.stop(); at = Math.max(0, Math.min(most, at + d)); }
    NumberAnimation { id: glide; target: root; property: "at"; duration: Config.motion.enabled ? 260 * Config.motion.speed : 0; easing.type: Easing.OutCubic }
    Connections { target: root.page.item; ignoreUnknownSignals: true; function onGo(y) { root.to(y * root.k); } }
    // Whatever the keys go to comes into view.
    readonly property Item keyed: Window.activeFocusItem
    onKeyedChanged: {
        if (!scrolls || !open || !S.Popouts.keys || !keyed) return;
        for (let i = keyed; i !== paper; i = i.parent) if (!i) return;
        const y = keyed.mapToItem(paper, 0, 0).y * k, low = y + keyed.height * k;
        if (y < at + 20) to(y - 60); else if (low > at + height - 20) to(Math.min(y - 60, low - height + 60));
    }
    Item {
        anchors.fill: parent; clip: root.scrolls
        Item { id: paper; y: -Math.round(root.at); width: 1516; height: root.page?.height ?? 936; scale: root.k; transformOrigin: Item.TopLeft }
        WheelHandler {
            enabled: root.scrolls; acceptedDevices: PointerDevice.AllDevices
            // A wheel goes by whole notches. A touchpad says how far your fingers went.
            onWheel: event => { const turn = event.angleDelta.y, notch = turn !== 0 && turn % 120 === 0; root.by(-(notch || event.pixelDelta.y === 0 ? turn * 0.9 : event.pixelDelta.y * 1.5)); }
        }
    }
    // Built of blocks, like the levels.
    Item {
        id: bar
        visible: root.scrolls
        anchors { right: parent.right; rightMargin: 28 * root.k - 16 } width: 8; height: parent.height
        readonly property int count: Math.max(0, Math.floor(height / 12))
        readonly property real share: root.height / (root.height + root.most)
        Repeater { model: bar.count; Rectangle { required property int index; readonly property real mid: (index + 0.5) / bar.count; readonly property real from: root.at / (root.height + root.most); y: index * 12; width: 8; height: 9; color: mid >= from && mid <= from + bar.share ? Theme.acid : Theme.dim } }
        MouseArea {
            anchors { fill: parent; leftMargin: -6; rightMargin: -10 } cursorShape: Qt.PointingHandCursor
            function put(y) { glide.stop(); root.at = Math.max(0, Math.min(root.most, (y / height - bar.share / 2) * (root.height + root.most))); }
            onPressed: mouse => put(mouse.y)
            onPositionChanged: mouse => put(mouse.y)
        }
    }
}
