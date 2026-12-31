pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Mpris

// The player to show: whichever is playing, or else the last one that was.
Singleton {
    id: root
    // playerctld only repeats another player.
    readonly property var players: Mpris.players.values.filter(p => !p.dbusName.endsWith(".playerctld") && p.trackTitle)
    readonly property var active: players.filter(p => p.isPlaying)
    property var player: null
    onPlayersChanged: pick()
    onActiveChanged: pick()
    Component.onCompleted: pick()
    function pick() {
        if (active.includes(player)) return;
        const next = active[0] ?? (players.includes(player) ? player : players[0] ?? null);
        if (next !== player) player = next;
    }
    readonly property bool present: player !== null
    readonly property bool playing: player?.isPlaying ?? false
    readonly property string title: player?.trackTitle ?? ""
    readonly property string artist: player?.trackArtist ?? ""
    readonly property real length: player?.lengthSupported ? player.length : 0
    readonly property real position: player?.positionSupported ? player.position : 0
    readonly property real progress: length > 0 ? Math.max(0, Math.min(1, position / length)) : 0

    function time(seconds) {
        const s = Math.max(0, Math.floor(seconds)), h = Math.floor(s / 3600), m = Math.floor(s / 60) % 60;
        return (h > 0 ? h + ":" + String(m).padStart(2, "0") : m) + ":" + String(s % 60).padStart(2, "0");
    }
    function toggle() { if (player?.canTogglePlaying) player.togglePlaying(); }
    function skip(by) {
        if (by > 0 && player?.canGoNext) player.next();
        else if (by < 0 && player?.canGoPrevious) player.previous();
    }
    // Players do not announce their position, so ask once a second while playing.
    Timer { interval: 1000; repeat: true; running: root.playing; onTriggered: root.player.positionChanged() }
}
