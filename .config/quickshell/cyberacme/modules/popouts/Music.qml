import QtQuick
import Quickshell
import qs.theme
import qs.config
import qs.components
import qs.services as S

import Quickshell.Services.Mpris

// What is playing, with its controls. Its settings are in the settings menu, under Motion and Notifications.
Sections {
    id: root
    name: "music"
    line: Theme.music
    parts: ({ song: song, position: position, players: players, volume: volume })
    gone: several ? ({}) : ({ players: "Shows when more than one app is playing" })
    lacks: S.Audio.ready ? [] : ["volume"]
    readonly property var player: S.Media.player
    readonly property bool several: S.Media.players.length > 1
    Component.onCompleted: S.Media.coverWanted = true
    Component.onDestruction: S.Media.coverWanted = false
    onPlayerChanged: if (player === null && !embedded) S.Popouts.close()

    // The cover fills the corner. In a narrow one it goes above the rest.
    Component {
        id: song
        Item {
            id: box
            readonly property bool slim: width < 560
            readonly property real cover: slim ? Math.min(width, 250) : 250
            readonly property real tx: slim ? 24 : cover + 23
            readonly property real ty: slim ? cover : 0
            implicitHeight: slim ? cover + (keys.across ? 244 : 308) : 250
            Cover { width: box.cover; height: box.cover; source: S.Media.cover }
            Label { x: box.tx; y: box.ty + (box.slim ? 16 : 24); width: box.width - x - 20; role: "display"; font.pixelSize: 30; minimumPixelSize: 17; fontSizeMode: Text.HorizontalFit; text: S.Media.title || "Nothing playing" }
            Label { x: box.tx + 1; y: box.ty + (box.slim ? 58 : 68); width: box.width - x - 20; font.pixelSize: 17; text: S.Media.artist }
            Label { x: box.tx + 1; y: box.ty + (box.slim ? 84 : 96); width: box.width - x - 20; font.pixelSize: 14; text: root.player?.trackAlbum ?? ""; color: Theme.quiet }
            AppGlyph { x: box.tx + 1; y: box.ty + (box.slim ? 114 : 132); width: 22; height: 22; app: root.player?.desktopEntry || root.player?.identity || "music"; color: Theme.music }
            Label { x: box.tx + 32; y: box.ty + (box.slim ? 116 : 134); width: box.width - x - 20; font.pixelSize: 14; text: root.player ? (S.Media.playing ? "Playing in " : "Paused in ") + root.player.identity : "" }
            Flow {
                id: keys
                x: box.tx + 1; y: box.ty + (box.slim ? 154 : 176); width: box.width - x; spacing: 6
                readonly property bool across: width > 330
                Press { width: box.width < 260 ? 44 : 58; height: 54; icon: "previous"; enabled: root.player?.canGoPrevious ?? false; onPressed: S.Media.skip(-1) }
                Press { width: box.width < 260 ? 62 : 90; height: 54; icon: S.Media.playing ? "pause" : "play"; selected: true; focus: true; enabled: root.player?.canTogglePlaying ?? false; onPressed: S.Media.toggle() }
                Press { width: box.width < 260 ? 44 : 58; height: 54; icon: "next"; enabled: root.player?.canGoNext ?? false; onPressed: S.Media.skip(1) }
                Press { width: 50; height: 54; icon: "shuffle"; base: Theme.ink; visible: root.player?.shuffleSupported ?? false; selected: root.player?.shuffle ?? false; onPressed: root.player.shuffle = !root.player.shuffle }
                Press {
                    width: 50; height: 54; icon: "repeat"; base: Theme.ink; visible: root.player?.loopSupported ?? false
                    readonly property var state: root.player?.loopState ?? MprisLoopState.None
                    selected: state !== MprisLoopState.None
                    // Off, the whole list, this track.
                    onPressed: root.player.loopState = state === MprisLoopState.None ? MprisLoopState.Playlist : state === MprisLoopState.Playlist ? MprisLoopState.Track : MprisLoopState.None
                    Label { visible: parent.parent.state === MprisLoopState.Track; x: 34; y: 8; font { bold: true; pixelSize: 12 } text: "1"; color: Theme.ink }
                }
            }
        }
    }

    // Players do not share the real wave, so its shape comes from the track's name. The position is real.
    Component {
        id: position
        Item {
            implicitHeight: 96
            Item {
                id: wave
                width: parent.width; height: 68
                readonly property int many: Math.max(8, Math.floor((width + 3) / 8))
                readonly property bool seekable: (root.player?.canSeek ?? false) && S.Media.length > 0
                property real dragged: -1
                readonly property real place: dragged >= 0 ? dragged : S.Media.progress
                readonly property var shape: {
                    let seed = 7; for (const c of S.Media.title + S.Media.artist) seed = (seed * 31 + c.charCodeAt(0)) % 2147483647;
                    const out = [];
                    for (let i = 0; i < many; i++) { seed = seed * 48271 % 2147483647; out.push(0.16 + 0.42 * Math.abs(Math.sin(i * (0.21 + seed % 7 / 900) + S.Media.title.length)) + 0.42 * (seed % 1000) / 1000 * Math.abs(Math.cos(i * 0.07))); }
                    return out;
                }
                Repeater {
                    model: wave.many
                    Rectangle {
                        required property int index
                        x: index * 8; width: 5; height: Math.round(Math.min(1, wave.shape[index] ?? 0) * 60); anchors.verticalCenter: parent.verticalCenter
                        color: index / wave.many < wave.place ? Theme.music : Theme.dim
                    }
                }
                Rectangle { visible: S.Media.length > 0; x: Math.round(wave.place * (wave.width - 5)); width: 5; height: parent.height; color: Theme.acid }
                MouseArea {
                    anchors.fill: parent; enabled: wave.seekable; cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    function at(x) { return Math.max(0, Math.min(1, x / width)); }
                    onPressed: mouse => wave.dragged = at(mouse.x)
                    onPositionChanged: mouse => wave.dragged = at(mouse.x)
                    onReleased: { root.player.position = wave.dragged * S.Media.length; wave.dragged = -1; }
                    onCanceled: wave.dragged = -1
                }
            }
            Label { y: 78; font { bold: true; pixelSize: 14 } text: S.Media.time(wave.place * S.Media.length) }
            Label { anchors.horizontalCenter: parent.horizontalCenter; y: 78; visible: wave.seekable && parent.width > 300; font.pixelSize: 14; text: "Drag to skip ahead"; color: Theme.quiet }
            Label { anchors.right: parent.right; y: 78; visible: S.Media.length > 0; font.pixelSize: 14; text: S.Media.time(S.Media.length); color: Theme.quiet }
        }
    }
    Component {
        id: players
        Item {
            id: box
            readonly property int shown: Math.min(3, S.Media.players.length)
            readonly property int across: width > 430 ? shown : 1
            implicitHeight: list.height
            Grid {
                id: list
                spacing: 10; columns: Math.max(1, box.across)
                Repeater {
                    model: box.shown
                    Choice {
                        required property int index
                        readonly property var p: S.Media.players[index] ?? null
                        width: (box.width - 10 * (box.across - 1)) / box.across; height: 54
                        app: p?.desktopEntry || p?.identity || "music"; title: p?.identity ?? ""; detail: p ? (p.isPlaying ? "Playing" : "Paused") : ""
                        base: p === root.player ? Theme.bone : Theme.tile
                        onPressed: S.Media.choose(p)
                    }
                }
            }
        }
    }
    // The computer's volume, the same as on the bar. An app's own is in the volume popout.
    Component {
        id: volume
        Item {
            id: box
            readonly property bool slim: width < 380
            implicitHeight: slim ? 44 : 20
            Label { font.pixelSize: 14; text: "Volume"; color: Theme.quiet }
            SegmentBar { x: box.slim ? 0 : 76; y: box.slim ? 28 : 1; width: box.width - x - (box.slim ? 0 : 76); height: 16; count: Math.round(width / 8); color: S.Audio.muted ? Theme.steel : Theme.music; editable: true; step: Config.volume.step / 100; value: S.Audio.percent / 100; onMoved: v => S.Audio.set(v) }
            Label { anchors.right: parent.right; font.bold: true; text: S.Audio.muted ? "Off" : S.Audio.percent; color: S.Audio.muted ? Theme.quiet : Theme.bone }
        }
    }
}
