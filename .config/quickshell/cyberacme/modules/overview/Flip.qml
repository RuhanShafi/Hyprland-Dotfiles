import QtQuick
import Quickshell
import qs.theme
import qs.config
import qs.components
import qs.modules.settings
import qs.services as S

// Flip 3D: whole workspaces, or every window, standing behind each other at a slant. The windows you see leave
// their places for it, and the front one breaks apart when you go on and builds up again at the back.
Page {
    id: root
    gradual: true
    readonly property var o: S.Overview
    readonly property bool apart: o.view === "windows"
    readonly property int home: o.open ? origin : o.chosen // the workspace whose windows are in their own places at lift 1
    readonly property int count: o.cards.length
    readonly property real between: Math.min(1, 8 / Math.max(1, count - 1)) // any number of them fits
    property real at: 0                // which one is in front, without end
    Component.onCompleted: at = o.turn
    Connections {
        target: S.Overview
        function onFlipped() { root.go(); }
        function onPlaced(by, gone) { root.at += by; if (gone) root.at = Math.round(root.at) - 1; root.go(); }
    }
    function go() {
        const way = Math.abs(o.turn - at);
        slip.easing.type = slip.running ? Easing.OutCubic : Easing.InOutCubic; slip.stop();
        if (!Config.motion.enabled || way < 0.001) { at = o.turn; return; }
        slip.to = o.turn; slip.duration = Math.min(800, 360 * Math.sqrt(Math.max(1, way))) * Config.motion.speed; slip.start();
    }
    NumberAnimation { id: slip; target: root; property: "at" }
    readonly property bool effects: Config.overview.effects
    property int tick: 0
    Timer { interval: 70; repeat: true; running: root.effects && S.Overview.open && root.lift === 0 && Config.motion.enabled; onTriggered: root.tick++ }
    function onPage(x, y, w, h) { const k = canvas.scale; return Qt.rect((x - canvas.x - canvas.width * (1 - k) / 2) / k, (y - canvas.y - canvas.height * (1 - k) / 2) / k, w / k, h / k); }

    Repeater {
        model: ScriptModel { values: root.o.cards }
        Lean {
            id: card
            required property var modelData
            readonly property int index: root.o.cards.indexOf(modelData)
            readonly property int place: root.apart ? root.o.windows.findIndex(list => list.includes(modelData)) : modelData
            readonly property var about: root.apart ? modelData.lastIpcObject : null
            readonly property bool mine: place === root.home
            readonly property bool front: index === root.o.front
            // 0 in front, counting back. Between the last and the first, it goes out in front and comes in behind.
            readonly property real raw: root.count < 2 ? 0 : ((index - root.at) % root.count + root.count) % root.count
            readonly property real rest: root.count - raw
            readonly property bool over: root.count > 1 && raw > root.count - 1 && rest > 0.001
            property real come: 0
            readonly property bool wanted: mine || root.settled
            function appear() { arrive.stop(); if (!Config.motion.enabled) { come = wanted ? 1 : 0; return; } arrive.to = wanted ? 1 : 0; arrive.duration = (wanted ? 300 + Math.min(8, raw) * 45 : 200) * Config.motion.speed; arrive.start(); }
            onWantedChanged: appear()
            Component.onCompleted: if (mine) come = 1; else if (wanted) appear()
            NumberAnimation { id: arrive; target: card; property: "come" }
            readonly property real reveal: come * (!over || !root.o.open && mine ? 1 : rest < 0.5 ? 1 - 2 * rest : 2 * rest - 1)

            width: root.apart ? Math.max(1, about?.size?.[0] ?? 960) : 960; height: root.apart ? Math.max(1, about?.size?.[1] ?? 540) : 540
            flat: root.apart ? root.onPage((about?.at?.[0] ?? 0) - (root.o.monitor?.x ?? 0), (about?.at?.[1] ?? 0) - (root.o.monitor?.y ?? 0), width, height) : root.onPage(0, 0, root.width, root.height)
            lift: mine ? root.lift : 0
            back: (over ? rest < 0.5 ? -rest : raw : rest <= 0.001 ? 0 : raw) * root.between
            z: !root.o.open && mine ? 300 - index + (front ? 300 : 0) : 100 - back
            visible: root.ready && reveal > 0
            edge: front ? Theme.acid : spot.containsMouse ? Theme.bone : Theme.steel
            stroke: front ? 4 : spot.containsMouse ? 3 : 1.5
            clear: reveal

            Item {
                anchors.fill: parent; opacity: root.effects ? 1 : card.reveal
                Loader { anchors.fill: parent; sourceComponent: root.apart ? sole : desk }
                Component { id: desk; Desk { place: card.place; live: card.front && root.o.open && root.lift === 0; photo: card.place === root.origin && root.stillTrue ? root.still : null } }
                Component { id: sole; Shown { window: card.modelData; live: card.front && root.o.open && root.lift === 0 } }
                // Further back is darker.
                Rectangle { anchors.fill: parent; visible: root.effects; color: Theme.ink; opacity: Math.min(0.55, Math.max(0, card.back) * 0.11) * (1 - card.lift) }
                // What it is, in the corner that always shows.
                Rectangle {
                    readonly property real unit: card.width / card.flat.width / card.size
                    width: 76 * unit; height: width; opacity: 1 - card.lift; color: card.front ? Theme.acid : Theme.bone
                    AppGlyph { visible: root.apart; anchors.centerIn: parent; width: parent.width * 0.6; height: width; app: root.apart ? root.o.app(card.modelData) : ""; color: Theme.ink; arrive: false }
                    Label { visible: !root.apart; anchors.centerIn: parent; role: "display"; font.pixelSize: parent.width * 0.68; text: card.place + 1; color: Theme.ink }
                }
                layer { enabled: true; smooth: true; mipmap: true; textureSize: root.apart ? Qt.size(0, 0) : Qt.size(1920, 1080) }
                layer.effect: ShaderEffect {
                    readonly property vector2d size: Qt.vector2d(card.width, card.height)
                    readonly property vector2d shape: size
                    readonly property real cell: 10 * card.width / card.flat.width
                    readonly property real reveal: root.effects ? card.reveal : 1
                    readonly property real raw: !root.effects ? 0 : Math.min(0.5, Math.max(0, card.back) * 0.1) * (1 - card.lift)
                    readonly property real live: !root.effects || card.lift > 0 || card.front || !Config.motion.enabled ? 0 : 0.06
                    readonly property real tick: root.tick + card.place * 90
                    readonly property real seed: card.place * 0.37 + card.index * 0.11
                    readonly property color dark: Theme.ink
                    readonly property color light: Theme.mix(Theme.accent, Theme.ink, 0.35)
                    readonly property color hot: Theme.mix(Theme.bone, Theme.ink, 0.15)
                    readonly property real jolt: 0
                    fragmentShader: Qt.resolvedUrl("../../theme/shaders/data.frag.qsb")
                }
                MouseArea {
                    id: spot
                    anchors.fill: parent; enabled: root.settled; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                    onClicked: mouse => { if (!root.apart) root.o.go(card.place); else if (mouse.button === Qt.MiddleButton) S.Closing.close(card.modelData); else root.o.goWindow(card.modelData); }
                }
            }
        }
    }

    // ---- What is in front
    readonly property var chosen: o.cards[o.front] ?? null
    readonly property var inside: o.windows[o.chosen]
    readonly property string named: chosen === null ? "No windows open" : apart ? S.Apps.title(o.app(chosen)) : inside.length === 0 ? "Empty" : [...new Set(inside.map(w => S.Apps.title(o.app(w))))].join(", ")
    readonly property string about: chosen === null ? "Esc goes back" : apart ? chosen.title : inside.map(w => w.title).join(", ")
    readonly property string key: chosen === null ? "" : apart ? chosen.address : String(chosen)
    onKeyChanged: caption.again()
    Build {
        id: caption
        x: 48; y: 846; z: 150; width: 640; height: 190; cell: 6; from: Qt.vector2d(0, 1); enter: 260; leave: 120
        shown: root.settled
        Row {
            spacing: 12
            Rectangle { visible: root.chosen !== null; width: where.implicitWidth + 24; height: 34; color: Theme.acid; Label { id: where; anchors.centerIn: parent; font { bold: true; pixelSize: 15 } color: Theme.ink; text: "Workspace " + (root.o.chosen + 1) + (root.o.chosen === root.origin ? ", you are here" : "") } }
            Label { visible: root.count > 1; height: 34; verticalAlignment: Text.AlignVCenter; font.pixelSize: 15; text: (root.o.front + 1) + " of " + root.count }
        }
        Label { y: 48; width: 640; role: "display"; font.pixelSize: 54; text: root.named }
        Label { y: 122; width: 640; font.pixelSize: 16; text: root.about; color: Theme.mix(Theme.quiet, Theme.bone, 0.5) }
    }
    Build {
        x: 1290; y: 24; z: 150; width: 594; height: 52; cell: 6; from: Qt.vector2d(0, -1); leave: 140
        shown: root.settled && root.o.finds
        Find { width: 594; text: root.o.find; hint: "Type to find a window" }
        Label { visible: root.o.find !== ""; anchors { right: parent.right; rightMargin: 20 } y: 17; font.pixelSize: 14; color: Theme.ink; text: root.o.matches.length === 0 ? "No window matches" : root.o.matches.length + " found" }
    }
    Build {
        x: 1884 - width; y: 1012; z: 150; width: keys.width; height: 28; cell: 6; from: Qt.vector2d(0, 1); leave: 140
        shown: root.settled
        Row {
            id: keys
            spacing: 26
            Hint { first: true; key: "Tab"; text: "Flip"; run: () => root.o.flip(1) }
            Hint { key: root.o.holding ? "Let go" : "Enter"; text: "Go there"; run: () => root.o.enter() }
            Hint { visible: root.apart; key: "Del"; text: "Close it" }
            Hint { key: "1 to 0"; text: "Workspace" }
            Hint { key: "Esc"; text: "Back"; run: () => root.o.leave() }
        }
    }
}
