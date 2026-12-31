pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Sound levels from cava, 0 to `steps`. Runs only while music plays and something shows it.
Singleton {
    id: root
    readonly property int bars: 32
    readonly property int steps: 5
    property int watchers: 0
    property var levels: []
    readonly property bool wanted: Config.bar.spectrum && watchers > 0 && Media.playing

    Process {
        id: cava
        running: root.wanted
        stdinEnabled: true
        command: ["cava", "-p", "/dev/stdin"]
        onStarted: {
            write("[general]\nframerate = 20\nbars = " + root.bars + "\nsleep_timer = 5\n[output]\nmethod = raw\nraw_target = /dev/stdout\ndata_format = ascii\nascii_max_range = " + root.steps + "\nchannels = mono\n[smoothing]\nnoise_reduction = 60\n");
            stdinEnabled = false;
        }
        stdout: SplitParser {
            onRead: line => {
                const next = line.split(";", root.bars).map(Number);
                // Most frames repeat once rounded, and a repeat redraws nothing.
                if (next.some((v, i) => v !== root.levels[i])) root.levels = next;
            }
        }
        onExited: { root.levels = []; stdinEnabled = true; }
    }
}
