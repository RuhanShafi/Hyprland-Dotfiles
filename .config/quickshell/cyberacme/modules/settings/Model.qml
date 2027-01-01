import QtQuick
import qs.theme
import qs.config
import qs.components
import qs.modules.overview
import qs.services as S

// A small model of one kind of overview, which goes on by itself while `playing`.
Item {
    id: root
    property string view: "stack"
    property bool playing: false
    readonly property var used: [0, 1, 3, 6]
    readonly property var seats: Config.overview.empty ? [0, 1, 2, 3, 4, 5, 6, 7, 8, 9] : used
    readonly property int count: view === "windows" ? 6 : seats.length
    property int turn: 0
    readonly property int chosen: (turn % count + count) % count
    property real at: turn
    Behavior on at { enabled: Config.motion.enabled; NumberAnimation { duration: 420; easing.type: Easing.InOutCubic } }
    Timer { interval: 1500; repeat: true; running: root.playing && Config.motion.enabled; onTriggered: root.turn++ }
    clip: true
    Rectangle { anchors.fill: parent; color: Theme.ink }

    Item {
        width: 1920; height: 1080; scale: root.width / 1920; transformOrigin: Item.TopLeft
        Loader { anchors.fill: parent; sourceComponent: root.view === "stack" ? stack : flip }
    }
    Component {
        id: flip
        Item {
            Repeater {
                model: root.count
                Lean {
                    id: card
                    required property int index
                    readonly property int seat: root.view === "windows" ? index : root.seats[index] ?? 0
                    readonly property bool full: root.view === "windows" || root.used.includes(seat)
                    readonly property real raw: ((index - root.at) % root.count + root.count) % root.count
                    readonly property real rest: root.count - raw
                    readonly property bool over: raw > root.count - 1 && rest > 0.001
                    readonly property bool front: root.chosen === index
                    // Windows come in all sizes.
                    width: root.view === "windows" ? [1900, 1250, 1900, 940, 1500, 1100][index] : 1900; height: root.view === "windows" ? [1040, 1040, 1040, 1040, 800, 700][index] : 1040
                    back: (over ? rest < 0.5 ? -rest : raw : rest <= 0.001 ? 0 : raw) * Math.min(1, 8 / (root.count - 1)); z: 100 - back
                    clear: over ? rest < 0.5 ? 1 - 2 * rest : 2 * rest - 1 : 1
                    edge: front ? Theme.acid : Theme.steel; stroke: front ? 10 : 5
                    Build {
                        anchors.fill: parent; still: true; seed: 0.3; cell: 40; amount: card.clear; from: Qt.vector2d(0, 1)
                        Rectangle { anchors.fill: parent; color: Theme.panel }
                        Image { visible: card.full; anchors.fill: parent; source: S.Settings.shot(card.seat + 10, true); fillMode: Image.PreserveAspectCrop; asynchronous: true }
                        Rectangle { anchors.fill: parent; color: Theme.ink; opacity: Math.min(0.55, Math.max(0, card.back) * 0.11) }
                        Rectangle { width: 210; height: 210; color: card.front ? Theme.acid : Theme.bone; Label { anchors.centerIn: parent; role: "display"; font.pixelSize: 150; color: Theme.ink; text: root.view === "windows" ? "" : (card.seat ?? 0) + 1 } AppGlyph { visible: root.view === "windows"; anchors.centerIn: parent; width: 130; height: 130; arrive: false; color: Theme.ink; app: ["firefox", "kitty", "code", "Claude", "spotify", "org.kde.dolphin"][card.index] ?? "" } }
                    }
                }
            }
        }
    }
    Component {
        id: stack
        Item {
            id: pile
            readonly property real step: Math.min(110, 414 / (root.count - 1))
            readonly property real tall: 920 / (root.count + 2)
            Repeater {
                model: root.count
                Item {
                    id: sheet
                    required property int index
                    readonly property bool mine: root.chosen === index
                    property real place: 26 + (414 - pile.step * (root.count - 1)) / 2 + index * pile.step + (index >= root.chosen ? 250 : 0)
                    property real slide: mine ? 70 : 120
                    Behavior on place { enabled: Config.motion.enabled; NumberAnimation { duration: Theme.enter * 2; easing.type: Easing.OutCubic } }
                    Behavior on slide { enabled: Config.motion.enabled; NumberAnimation { duration: Theme.enter * 2; easing.type: Easing.OutCubic } }
                    z: 10 - index; width: 960; height: 540
                    transform: Matrix4x4 { matrix: Qt.matrix4x4(539 / 960, 238 / 540, 0, sheet.slide, -211 / 960, 152 / 540, 0, sheet.place + 211, 0, 0, 1, 0, 0, 0, 0, 1) }
                    Rectangle { anchors.fill: parent; color: root.used.includes(root.seats[sheet.index]) ? Theme.mix(Theme.accent, Theme.ink, 0.45) : Theme.tile }
                    Image { visible: sheet.mine && root.used.includes(root.seats[sheet.index]); anchors.fill: parent; source: S.Settings.shot(root.seats[sheet.index] + 10, true); fillMode: Image.PreserveAspectCrop; asynchronous: true }
                    Rectangle { anchors.fill: parent; color: "transparent"; border { width: sheet.mine ? 16 : 8; color: sheet.mine ? Theme.acid : Theme.steel } }
                }
            }
            Repeater {
                model: root.count
                Rectangle {
                    id: row
                    required property int index
                    readonly property bool mine: root.chosen === index
                    readonly property bool full: root.used.includes(root.seats[index])
                    x: 1000; width: 860; y: 80 + index * pile.tall + (index > root.chosen ? pile.tall * 2 : 0); height: pile.tall * (mine ? 3 : 1) - 8; color: mine ? Theme.acid : Theme.panel
                    Behavior on y { enabled: Config.motion.enabled; NumberAnimation { duration: Theme.enter * 2; easing.type: Easing.OutCubic } }
                    Label { x: 24; y: Math.min(20, (pile.tall - 8 - height) / 2); role: "display"; font.pixelSize: Math.min(70, pile.tall * 0.72); text: (root.seats[row.index] ?? 0) + 1; color: row.mine ? Theme.ink : row.full ? Theme.bone : Theme.dim }
                    Rectangle { visible: row.full; x: 160; y: Math.min(40, pile.tall * 0.3); width: 420; height: 20; color: row.mine ? Theme.ink : Theme.steel }
                }
            }
        }
    }
}
