pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Mpris
import qs.config

// Decides when the small Spotify card is up: for a few seconds after a new song or a resume.
// Spotify only, whatever the bar shows. modules/nowplaying draws it.
Singleton {
    id: root
    readonly property bool on: Config.nowPlaying.show
    function set(value) { return Config.set("nowPlaying.show", value); }
    function isSpotify(p) { return p !== null && (p.desktopEntry === "spotify" || /\.spotify(\.|$)/.test(p.dbusName)); }

    readonly property var player: Mpris.players.values.find(p => isSpotify(p)) ?? null
    readonly property bool playing: player?.isPlaying ?? false
    property string screen: ""
    // The music popout says the same in the same place, so never both.
    readonly property bool shown: on && playing && hold.running && Popouts.current !== "music"

    onPlayingChanged: if (playing) announce()
    onSongChanged: if (playing) announce()
    // A song and its cover arrive in pieces, so this waits for them, but not for long.
    function announce() { if (!on || early.running) return; settle.tries = 0; settle.restart(); }
    Timer {
        id: settle
        property int tries: 0
        interval: 120
        onTriggered: {
            if (file.busy && ++tries < 8) return restart();
            if (!root.playing || root.title === "") return;
            if (!root.shown) root.screen = Hyprland.focusedMonitor?.name ?? "";
            hold.restart();
        }
    }
    Timer { id: hold; interval: Config.nowPlaying.ms }
    // What was already playing when the shell starts is not news.
    Timer { id: early; interval: 2500; running: true }

    // The window exists only while there is something to show, or it is breaking up.
    property bool present: false
    onShownChanged: { if (shown) { away.stop(); present = true; } else away.restart(); }
    Timer { id: away; interval: 600; onTriggered: root.present = false }

    // Kept after Spotify closes, so the card does not empty as it leaves.
    property string title: ""
    property string artist: ""
    property string album: ""
    property string art: ""
    readonly property string song: title + "\n" + artist
    readonly property var track: player ? [player.trackTitle, player.trackArtist, player.trackAlbum, player.trackArtUrl] : null
    onTrackChanged: if (track) { art = track[3] ?? ""; album = track[2] ?? ""; artist = track[1] ?? ""; title = track[0] ?? ""; }

    readonly property string cover: file.source
    CoverFile { id: file; name: "spotify"; wanted: root.on && root.playing; art: root.art }
}
