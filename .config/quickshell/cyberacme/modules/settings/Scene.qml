import QtQuick
import qs.theme
import qs.config
import qs.services as S

// A desktop with windows on it, as your own would look: your bars, your gaps, borders and corners.
// What is in the windows is drawn, see Mock.qml. `windows` is [[kind, x, y, width, height], ...] in parts of the room there is.
Item {
    id: root
    property var windows: [["terminal", 0, 0, 0.5, 1], ["code", 0.5, 0, 0.5, 1]]
    property int picture: 0
    property real zoom: width / 1920
    property bool bars: true
    property real large: 1             // what is in the windows, when it would be too small to make out
    property int front: 0              // the window in use
    readonly property var now: Config.windows
    readonly property string on: S.Settings.screen
    function room(side) { return bars ? S.Sides[side](on) * zoom : 0; }
    clip: true
    MiniBars { anchors.fill: parent; zoom: root.zoom; picture: root.picture; screen: S.Settings.output; topAt: root.bars ? S.Sides.of(root.on, "top") : "off"; railAt: root.bars ? S.Sides.of(root.on, "rail") : "off" }
    Item {
        id: desk
        readonly property real pad: (root.now.edge - root.now.between / 2) * root.zoom
        x: root.room("left") + pad; y: root.room("top") + pad; width: root.width - x - root.room("right") - pad; height: root.height - y - root.room("bottom") - pad
        Repeater {
            model: root.windows
            Pane {
                id: pane
                required property var modelData
                required property int index
                readonly property real half: root.now.between / 2 * root.zoom
                x: modelData[1] * desk.width + half; y: modelData[2] * desk.height + half; width: modelData[3] * desk.width - 2 * half; height: modelData[4] * desk.height - 2 * half
                zoom: root.zoom; edge: index === root.front ? Theme.acid : Theme.steel
                color: Qt.alpha(Theme.ink, (index === root.front ? root.now.active : root.now.others) / 100)
                Mock { anchors.fill: parent; kind: pane.modelData[0]; zoom: root.zoom * root.large; seed: root.picture + 1 + pane.index * 3 }
            }
        }
    }
}
