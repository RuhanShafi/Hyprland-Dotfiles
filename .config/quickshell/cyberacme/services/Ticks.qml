pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// A short sound when you change the volume, so that you hear how loud it is. Not while an app plays something, as you
// hear it then anyway. The sound is theme/sounds/volume.wav.
Singleton {
    id: root
    readonly property string node: "cyberacme-volume"
    property bool again: false         // asked for while the last one was just starting
    property bool quiet: false         // what the last look said
    property double last: 0
    function play() {
        if (!Config.volume.sound) return;
        if (pause.running || ask.running) { again = true; return; }
        again = false; pause.start();
        // For several in a row one look is enough, and the next would only hear the sound before it.
        const now = Date.now(), same = now - last < 700;
        last = now;
        if (!same) ask.running = true; else if (quiet) sound();
    }
    function sound() { Quickshell.execDetached(["pw-play", "--media-role", "Notification", "-P", JSON.stringify({ "node.name": node, "media.name": "Volume", "application.name": "CyberAcme" }), Quickshell.shellPath("theme/sounds/volume.wav")]); }
    // While a key is held, not more often than this.
    Timer { id: pause; interval: 110; onTriggered: if (root.again) root.play() }
    Process {
        id: ask
        command: [Quickshell.shellPath("scripts/quiet.sh"), Media.playing ? "playing" : ""]
        onExited: code => {
            root.quiet = code === 0; root.last = Date.now();
            if (root.quiet) root.sound();
            root.again = false;
        }
    }
}
