import QtQuick
import Quickshell
import qs.theme
import qs.config
import qs.components
import qs.services as S

// Level, where sound goes, each app and the microphone.
Sections {
    id: root
    name: "volume"
    parts: ({ level: level, outputs: outputs, apps: playing, microphone: microphone, more: more })
    readonly property var outs: S.Sound.outputs
    readonly property var apps: S.Sound.apps
    readonly property int appsHeight: Math.min(5, apps.length) * 52
    Component.onCompleted: { S.Sound.wanted = true; S.Microphone.listening = true; }
    Component.onDestruction: { S.Sound.wanted = false; S.Microphone.listening = false; }

    Component {
        id: level
        Item {
            id: box
            readonly property bool slim: width < 440
            implicitHeight: slim ? 184 : 87
            Press {
                x: -6; width: 170; height: 84; base: Theme.ink; bare: true
                onPressed: S.Audio.toggleMute()
                Label { anchors.centerIn: parent; width: 160; horizontalAlignment: Text.AlignHCenter; role: "display"; font.pixelSize: S.Audio.percent > 99 ? 58 : 72
                    text: S.Audio.muted ? "Off" : S.Audio.percent; color: parent.parent.lit ? Theme.ink : S.Audio.muted ? Theme.quiet : Theme.bone }
            }
            Ruler {
                x: box.slim ? 0 : 176; y: box.slim ? 96 : 0; width: box.width - x; height: 60; count: width > 380 ? 41 : 21; value: S.Audio.percent / 100; active: !S.Audio.muted
                activeFocusOnTab: true
                Keys.onLeftPressed: S.Audio.step(-1)
                Keys.onRightPressed: S.Audio.step(1)
                Rectangle { anchors { fill: parent; margins: -5 } visible: parent.activeFocus && S.Popouts.keys; color: "transparent"; border { color: Theme.acid; width: 2 } }
                MouseArea {
                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                    function send(x) { S.Audio.set(Math.max(0, Math.min(1, x / width))); }
                    onPressed: mouse => send(mouse.x)
                    onPositionChanged: mouse => send(mouse.x)
                    onWheel: wheel => S.Audio.step(Math.sign(wheel.angleDelta.y))
                }
            }
            Label { x: box.slim ? 0 : 176; y: box.slim ? 166 : 70; width: box.slim ? box.width : 200; font.pixelSize: 14; text: S.Sound.title(S.Audio.sink); color: Theme.quiet }
            Label { visible: box.width > 560; anchors.right: parent.right; y: 70; font.pixelSize: 14; text: "Click the number to " + (S.Audio.muted ? "unmute" : "mute"); color: Theme.quiet }
        }
    }
    Component {
        id: outputs
        Item {
            id: box
            readonly property int across: width < 330 ? 1 : width < 500 ? 2 : Math.max(2, Math.min(3, root.outs.length))
            implicitHeight: 20 + Math.ceil(root.outs.length / across) * 92
            Label { role: "display"; font.pixelSize: 18; text: "Play through" }
            Grid {
                y: 30; columns: box.across; spacing: 10
                Repeater {
                            model: root.outs.length
                    Choice {
                        required property int index
                        readonly property var node: root.outs[index] ?? null
                        width: Math.floor((box.width - 10 * (box.across - 1)) / box.across); height: 82
                        title: S.Sound.title(node); detail: node ? S.Sound.kind(node) : ""; icon: node ? S.Sound.icon(node) : "volume"
                        selected: node !== null && node === S.Audio.sink
                        onPressed: S.Sound.useOutput(node)
                    }
                }
            }
        }
    }
    Component {
        id: playing
        Item {
            id: box
            readonly property bool slim: width < 540
            implicitHeight: root.apps.length === 0 ? 52 : 32 + root.appsHeight
            Label { role: "display"; font.pixelSize: 18; text: "Apps" }
            Label { anchors.right: parent.right; y: 2; visible: root.apps.length > 0 && root.outs.length > 1 && !box.slim; font.pixelSize: 14; text: "Where it plays"; color: Theme.quiet }
            Label { y: 34; visible: root.apps.length === 0; font.pixelSize: 14; text: "No apps are playing sound"; color: Theme.quiet }
            Flickable {
                y: 32; width: box.width; height: root.appsHeight; contentHeight: root.apps.length * 52; clip: true; interactive: contentHeight > height
                boundsBehavior: Flickable.StopAtBounds
                Repeater {
                    model: root.apps.length
                    Item {
                        id: row
                        required property int index
                        readonly property var node: root.apps[index] ?? null
                        readonly property bool off: node?.audio?.muted ?? true
                        readonly property real level: node?.audio?.volume ?? 0
                        readonly property var places: root.outs
                        readonly property bool choose: places.length > 1
                        readonly property var here: links.linkGroups.find(l => root.outs.includes(l.target))?.target ?? S.Audio.sink
                        readonly property real levelW: box.slim ? box.width - 180 - (choose ? 44 : 0) : choose ? box.width - 392 : box.width - 242
                        y: index * 52; width: box.width; height: 52
                        PwLinks { id: links; node: row.node }
                        Press {
                            x: -8; y: 8; width: box.slim ? 124 : 174; height: 36; base: Theme.ink; bare: true
                            onPressed: row.node.audio.muted = !row.off
                            AppGlyph { x: 8; anchors.verticalCenter: parent.verticalCenter; width: 22; height: 22; app: row.node ? S.Sound.appClass(row.node) : "-"; color: name.color }
                            Label { id: name; x: 40; width: parent.width - 44; anchors.verticalCenter: parent.verticalCenter; role: "display"; font.pixelSize: 15; text: row.node ? S.Sound.appName(row.node) : ""; color: parent.parent.lit ? Theme.ink : row.off ? Theme.quiet : Theme.bone }
                        }
                        SegmentBar {
                            x: box.slim ? 126 : 176; y: 17; width: row.levelW; height: 18; count: Math.round(width / 8); editable: true
                            value: row.level; color: row.off ? Theme.steel : /spotify|music/i.test(name.text) ? Theme.music : Theme.bone
                            onMoved: v => { if (row.node?.audio) { row.node.audio.muted = false; row.node.audio.volume = v; } }
                        }
                        Label { x: box.width - (row.choose ? (box.slim ? 44 : 156) : 0) - 50; y: 17; width: 50; horizontalAlignment: Text.AlignRight; font.bold: true; text: row.off ? "Off" : Math.round(row.level * 100); color: row.off ? Theme.quiet : Theme.bone }
                        // Goes through the outputs in turn.
                        Press { visible: row.choose; x: box.width - width; y: 9; width: box.slim ? 38 : 142; height: 34; size: 13; bare: true
                            onPressed: S.Sound.move(row.node, row.places[(row.places.indexOf(row.here) + 1) % row.places.length])
                            Label { visible: !box.slim; x: 10; width: 106; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 13; text: S.Sound.title(row.here); color: parent.parent.front }
                            Glyph { x: parent.width - 24 - (box.slim ? 3 : 0); anchors.verticalCenter: parent.verticalCenter; width: 16; height: 16; name: "chevron-right"; color: parent.parent.front } }
                        Rectangle { y: 51; width: box.width; height: 1; color: Theme.line; visible: row.index < root.apps.length - 1 }
                    }
                }
            }
        }
    }
    Component {
        id: microphone
        Item {
            id: box
            readonly property bool slim: width < 480
            readonly property int many: Math.max(4, Math.floor(((slim ? width : width - 218) + 5) / 11))
            implicitHeight: !S.Microphone.ready ? 22 : slim ? 178 : 104
            Label { width: box.width - 50; role: "display"; font.pixelSize: 18; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 12; text: S.Microphone.ready ? "Microphone" : "No microphone found" }
            Label { anchors.right: parent.right; y: 1; visible: S.Microphone.ready; font.bold: true; text: S.Microphone.muted ? "Off" : S.Microphone.percent; color: S.Microphone.muted ? Theme.quiet : Theme.bone }
            // Live level, newest on the right. Nothing is recorded.
            Row {
                y: 30; height: 34; spacing: 5; visible: S.Microphone.ready
                property var past: []
                Timer { interval: 90; repeat: true; running: S.Microphone.ready; onTriggered: parent.past = [...parent.past, S.Microphone.muted ? 0 : S.Microphone.peak].slice(-box.many) }
                Repeater {
                    model: box.many
                    Rectangle { required property int index; readonly property real v: parent.past[parent.past.length - box.many + index] ?? 0
                        width: 6; height: Math.max(4, Math.round(Math.min(1, Math.sqrt(v)) * 34)); anchors.verticalCenter: parent.verticalCenter; color: S.Microphone.muted ? Theme.dim : Theme.bone }
                }
            }
            Press {
                x: box.slim ? -8 : box.width - width; y: box.slim ? 104 : 26; width: box.slim ? box.width + 8 : 204; height: 42; base: Theme.panel; bare: true; visible: S.Microphone.ready
                enabled: S.Sound.inputs.length > 1
                onPressed: S.Sound.useInput(S.Sound.inputs[(S.Sound.inputs.indexOf(S.Microphone.source) + 1) % S.Sound.inputs.length])
                Glyph { x: 8; anchors.verticalCenter: parent.verticalCenter; width: 22; height: 22; name: S.Microphone.muted ? "microphone-off" : "microphone"; color: parent.parent.lit ? Theme.ink : Theme.bone }
                Label { x: 40; width: parent.width - 44; y: parent.parent.enabled ? 5 : 13; font { bold: true; pixelSize: 13 } text: S.Sound.title(S.Microphone.source); color: parent.parent.lit ? Theme.ink : Theme.bone }
                Label { x: 40; y: 22; visible: parent.parent.enabled; font.pixelSize: 12; text: "Change"; color: parent.parent.soft }
            }
            SegmentBar { y: box.slim ? 80 : 86; width: box.slim ? box.width : box.width - 252; height: 16; count: Math.round(width / 8); visible: S.Microphone.ready; editable: true; value: S.Microphone.percent / 100; color: S.Microphone.muted ? Theme.steel : Theme.bone; onMoved: v => S.Microphone.source.audio.volume = v }
            Label { x: box.slim ? 0 : box.width - 164; y: box.slim ? 157 : 86; visible: S.Microphone.ready; font.pixelSize: 14; text: "Muted"; color: Theme.quiet }
            Switch { anchors.right: parent.right; y: box.slim ? 152 : 81; visible: S.Microphone.ready; on: S.Microphone.muted; onToggled: S.Microphone.toggleMute() }
        }
    }
    Component { id: more; Footer { implicitHeight: 45; inset: 24; text: "All sound settings"; onPressed: { Quickshell.execDetached(["pwvucontrol"]); S.Popouts.close(); } } }
}
