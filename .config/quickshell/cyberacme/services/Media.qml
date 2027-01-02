pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import qs.config

// The player to show: whichever is playing, or else the last one that was.
Singleton {
    id: root
    // playerctld only repeats another player.
    readonly property var players: Mpris.players.values.filter(p => !p.dbusName.endsWith(".playerctld") && p.trackTitle && wanted(p))
    // Only these, if the music widget names any. It may be part of a name.
    readonly property var named: String(Config.widgets.music?.players ?? "").toLowerCase().split(",").map(n => n.trim()).filter(n => n)
    function wanted(p) { return named.length === 0 || named.some(n => (p.identity + " " + p.dbusName).toLowerCase().includes(n)); }
    readonly property var active: players.filter(p => p.isPlaying)
    property var player: null
    onPlayersChanged: pick()
    onActiveChanged: pick()
    Component.onCompleted: pick()
    // Shows this player until it goes away or another one starts.
    function choose(which) { player = which; }
    function pick() {
        if (active.includes(player)) return;
        if (active.length > 0) { gap.stop(); had = true; player = active[0]; return; }
        if (players.includes(player)) { gap.stop(); return; }
        // Browsers drop their player, or its title, for a moment between videos.
        if (Mpris.players.values.includes(player) && wanted(player)) { if (!gap.running) gap.restart(); return; }
        if (had) moved.restart();
        player = players[0] ?? null; had = player !== null;
    }
    property bool had: false
    Timer { id: gap; interval: 2000; onTriggered: if (!root.players.includes(root.player)) root.player = root.players[0] ?? null }
    // Just fell back to a paused player, so a key press was probably meant for the last one.
    Timer { id: moved; interval: 2000 }
    // For the keyboard shortcuts.
    readonly property bool steady: !gap.running && !moved.running
    function seek(seconds) { if (player?.canSeek) player.seek(seconds); }
    readonly property bool present: player !== null
    readonly property bool playing: player?.isPlaying ?? false
    readonly property string title: player?.trackTitle ?? ""
    readonly property string artist: player?.trackArtist ?? ""
    readonly property real length: player?.lengthSupported ? player.length : 0
    readonly property real position: player?.positionSupported ? player.position : 0
    readonly property real progress: length > 0 ? Math.max(0, Math.min(1, position / length)) : 0

    readonly property bool coverEffect: Config.media.coverEffect
    function setCoverEffect(value) { return Config.set("media.coverEffect", value); }
    // Fetched only while the music popout is open.
    property bool coverWanted: false
    property int coverUsers: 0          // widgets that show it all the time
    readonly property string cover: file.source
    CoverFile { id: file; name: "cover"; wanted: root.coverWanted || root.coverUsers > 0; art: root.player?.trackArtUrl ?? "" }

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
