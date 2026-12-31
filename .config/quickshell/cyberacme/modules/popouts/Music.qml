import QtQuick
import Quickshell
import qs.theme
import qs.config
import qs.components
import qs.services as S

import Quickshell.Services.Mpris

// What is playing, with its controls.
Item {
    id: root
    readonly property color line: Theme.music
    readonly property var player: S.Media.player
    readonly property bool several: S.Media.players.length > 1
    implicitHeight: 434 + (several ? 78 : 0) + (volume.visible ? 52 : 0) + (card.visible ? 52 : 0)
    Component.onCompleted: S.Media.coverWanted = true
    Component.onDestruction: S.Media.coverWanted = false
    onPlayerChanged: if (player === null) S.Popouts.close()

    Cover { x: 3; width: 250; height: 250; source: S.Media.cover }
    Label { x: 276; y: 24; width: 342; role: "display"; font.pixelSize: 30; minimumPixelSize: 17; fontSizeMode: Text.HorizontalFit; text: S.Media.title }
    Label { x: 277; y: 68; width: 340; font.pixelSize: 17; text: S.Media.artist }
    Label { x: 277; y: 96; width: 340; font.pixelSize: 14; text: root.player?.trackAlbum ?? ""; color: Theme.quiet }
    AppGlyph { x: 277; y: 132; width: 22; height: 22; app: root.player?.desktopEntry || root.player?.identity || "music"; color: Theme.music }
    Label { x: 308; y: 134; width: 310; font.pixelSize: 14; text: (S.Media.playing ? "Playing in " : "Paused in ") + (root.player?.identity ?? "") }
    Row {
        x: 277; y: 176; spacing: 6
        Press { width: 58; height: 54; icon: "previous"; enabled: root.player?.canGoPrevious ?? false; onPressed: S.Media.skip(-1) }
        Press { width: 90; height: 54; icon: S.Media.playing ? "pause" : "play"; selected: true; focus: true; enabled: root.player?.canTogglePlaying ?? false; onPressed: S.Media.toggle() }
        Press { width: 58; height: 54; icon: "next"; enabled: root.player?.canGoNext ?? false; onPressed: S.Media.skip(1) }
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

    // Players do not share the real wave, so its shape comes from the track's name. The position is real.
    Item {
        id: wave
        x: 26; y: 268; width: 588; height: 68
        readonly property bool seekable: (root.player?.canSeek ?? false) && S.Media.length > 0
        property real dragged: -1
        readonly property real place: dragged >= 0 ? dragged : S.Media.progress
        readonly property var shape: {
            let seed = 7; for (const c of S.Media.title + S.Media.artist) seed = (seed * 31 + c.charCodeAt(0)) % 2147483647;
            const out = [];
            for (let i = 0; i < 74; i++) { seed = seed * 48271 % 2147483647; out.push(0.16 + 0.42 * Math.abs(Math.sin(i * (0.21 + seed % 7 / 900) + S.Media.title.length)) + 0.42 * (seed % 1000) / 1000 * Math.abs(Math.cos(i * 0.07))); }
            return out;
        }
        Repeater {
            model: 74
            Rectangle {
                required property int index
                x: index * 8; width: 5; height: Math.round(Math.min(1, wave.shape[index]) * 60); anchors.verticalCenter: parent.verticalCenter
                color: index / 74 < wave.place ? Theme.music : Theme.dim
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
    Label { x: 26; y: 346; font { bold: true; pixelSize: 14 } text: S.Media.time(wave.place * S.Media.length) }
    Label { anchors.horizontalCenter: parent.horizontalCenter; y: 346; visible: wave.seekable; font.pixelSize: 14; text: "Drag to skip ahead"; color: Theme.quiet }
    Label { anchors { right: parent.right; rightMargin: 26 } y: 346; visible: S.Media.length > 0; font.pixelSize: 14; text: S.Media.time(S.Media.length); color: Theme.quiet }

    Rectangle {
        id: players
        visible: root.several; x: 3; y: 376; width: root.width - 6; height: 78; color: Theme.panel
        Row {
            x: 21; y: 12; spacing: 10
            Repeater {
                model: Math.min(3, S.Media.players.length)
                Choice {
                    required property int index
                    readonly property var p: S.Media.players[index] ?? null
                    readonly property int shown: Math.min(3, S.Media.players.length)
                    width: (592 - 10 * (shown - 1)) / shown; height: 54
                    app: p?.desktopEntry || p?.identity || "music"; title: p?.identity ?? ""; detail: p ? (p.isPlaying ? "Playing" : "Paused") : ""
                    base: p === root.player ? Theme.bone : Theme.tile
                    onPressed: S.Media.choose(p)
                }
            }
        }
    }
    Item {
        id: volume
        visible: root.player?.volumeSupported ?? false
        x: 0; y: 378 + (root.several ? 78 : 0); width: root.width; height: 52
        Label { x: 27; y: 16; font.pixelSize: 14; text: "Volume"; color: Theme.quiet }
        SegmentBar { x: 100; y: 17; width: 440; height: 16; count: 55; color: Theme.music; editable: true; value: root.player?.volume ?? 0; onMoved: v => root.player.volume = v }
        Label { anchors { right: parent.right; rightMargin: 26 } y: 16; font.bold: true; text: Math.round((root.player?.volume ?? 0) * 100) }
    }
    Item {
        id: moving
        x: 0; y: volume.y + (volume.visible ? 52 : 0); width: root.width; height: 52
        Rectangle { x: 26; width: parent.width - 52; height: 1; color: Theme.line }
        Label { x: 27; y: 17; font.pixelSize: 14; text: "Datamosh cover"; color: Theme.quiet }
        Label { x: 160; y: 17; font.pixelSize: 14; text: "Here and on the small card" }
        Switch { anchors { right: parent.right; rightMargin: 26 } y: 13; on: S.Media.coverEffect; onToggled: on => S.Media.setCoverEffect(on) }
    }
    // Spotify only: the small card under the title in the bar.
    Item {
        id: card
        visible: S.NowPlaying.isSpotify(root.player)
        x: 0; y: moving.y + 52; width: root.width; height: 52
        Rectangle { x: 26; width: parent.width - 52; height: 1; color: Theme.line }
        Label { x: 27; y: 17; font.pixelSize: 14; text: "Announce songs"; color: Theme.quiet }
        Label { x: 160; y: 17; font.pixelSize: 14; text: "Small card for a new song or resume" }
        Switch { anchors { right: parent.right; rightMargin: 26 } y: 13; on: S.NowPlaying.on; onToggled: on => S.NowPlaying.set(on) }
    }
}
