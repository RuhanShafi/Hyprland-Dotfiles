pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// The laptop screen. brightnessctl does the writing, because it needs no extra permissions.
Singleton {
    id: root
    property string device: ""
    readonly property bool present: device !== "" && max > 0
    property int max: 0
    property int percent: 0
    property int wanted: -1
    signal adjusted()

    function read() {
        value.reload();
        const now = parseInt(value.text());
        if (max > 0 && now >= 0) percent = Math.round(now / max * 100);
    }
    function set(next) {
        if (!present) return false;
        percent = Math.max(Config.brightness.min, Math.min(100, Math.round(next)));
        wanted = percent;
        if (!write.running) write.start();
        adjusted();
        return true;
    }
    // Something else may have changed it, so look first. Lands on whole steps: 1, 5, 10...
    function step(by) {
        if (!present) return false;
        if (!write.running) read();
        const size = Config.brightness.step;
        return set(by > 0 ? (Math.floor(percent / size) + by) * size : (Math.ceil(percent / size) + by) * size);
    }

    Process {
        running: true
        command: ["sh", "-c", "cd /sys/class/backlight && for d in *; do [ -e $d/brightness ] && echo $d $(cat $d/max_brightness) && break; done"]
        stdout: StdioCollector {
            onStreamFinished: {
                const [name, top] = text.trim().split(" ");
                if (parseInt(top) > 0) { root.device = name; root.max = parseInt(top); root.read(); }
            }
        }
    }
    FileView { id: value; path: root.device ? "/sys/class/backlight/" + root.device + "/brightness" : ""; blockAllReads: true; printErrors: false }
    Process {
        id: write
        property int sent: -1
        function start() {
            sent = root.wanted;
            command = ["brightnessctl", "-q", "-d", root.device, "set", String(Math.max(1, Math.round(sent / 100 * root.max)))];
            running = true;
        }
        // While a key is held, only the newest value matters.
        onExited: if (root.wanted !== sent) Qt.callLater(start)
    }
}
