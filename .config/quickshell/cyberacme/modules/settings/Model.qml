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
    // What is open in this pretend session: the apps in turn, and what each workspace has on it.
    readonly property var kinds: ["web", "terminal", "code", "files", "music", "calendar"]
    readonly property var desks: ({ 0: [["web", 0, 0, 1, 1]], 1: [["terminal", 0, 0, 0.45, 1], ["code", 0.45, 0, 0.55, 1]], 3: [["files", 0, 0, 1, 1]], 6: [["music", 0, 0, 0.4, 1], ["calendar", 0.4, 0, 0.6, 1]] })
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
                        Loader {
                            active: card.full; anchors.fill: parent
                            sourceComponent: root.view === "windows" ? app : desk
                            Component { id: app; Rectangle { color: Theme.mix(Theme.panel, Theme.tile, 0.6); Mock { x: 190; width: parent.width - 190; height: parent.height; zoom: 2.3; seed: 10; kind: root.kinds[card.index] } } }
                            Component { id: desk; Scene { zoom: 1; bars: false; large: 1.7; picture: card.seat + 10; windows: root.desks[card.seat] ?? [] } }
                        }
                        Rectangle { anchors.fill: parent; color: Theme.ink; opacity: Math.min(0.55, Math.max(0, card.back) * 0.08) }
                        Rectangle { width: 210; height: 210; color: card.front ? Theme.acid : Theme.bone; Label { anchors.centerIn: parent; role: "display"; font.pixelSize: 150; color: Theme.ink; text: root.view === "windows" ? "" : (card.seat ?? 0) + 1 } AppGlyph { visible: root.view === "windows"; anchors.centerIn: parent; width: 130; height: 130; arrive: false; color: Theme.ink; app: ["firefox", "kitty", "code", "org.kde.dolphin", "spotify", "calinator"][card.index] ?? "" } }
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
                    Loader { active: sheet.mine && root.used.includes(root.seats[sheet.index]); anchors.fill: parent; sourceComponent: Scene { zoom: 0.5; bars: false; large: 2; picture: root.seats[sheet.index] + 10; windows: root.desks[root.seats[sheet.index]] ?? [] } }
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
                    Row {
                        visible: row.full; x: 160; y: Math.min(24, (pile.tall - 8 - height) / 2); spacing: 24
                        Repeater { model: root.desks[root.seats[row.index]] ?? []; AppGlyph { required property var modelData; width: Math.min(64, pile.tall * 0.6); height: width; arrive: false; color: row.mine ? Theme.ink : Theme.steel; app: ({ web: "firefox", terminal: "kitty", code: "code", files: "org.kde.dolphin", music: "spotify", calendar: "calinator" })[modelData[0]] } }
                    }
                }
            }
        }
    }
}
