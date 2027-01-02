pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Processor, memory and temperature, every two seconds. All 0 to 1 except `degrees`.
Singleton {
    id: root
    readonly property int keep: 24
    property real cpu: 0
    property var cpuHistory: []
    property real memory: 0
    property real used: 0              // bytes
    property var memoryHistory: []
    property real degrees: NaN         // NaN when there is no sensor
    property var degreesHistory: []    // from 30 to 100 degrees

    property var last: null
    property string sensor: ""

    FileView { id: stat; path: "/proc/stat"; blockAllReads: true }
    FileView { id: mem; path: "/proc/meminfo"; blockAllReads: true }
    FileView { id: temp; path: root.sensor; blockAllReads: true; printErrors: false }

    // Sensor numbers change between boots, so it is found by name.
    Process {
        running: true
        command: ["sh", "-c", "for want in k10temp zenpower coretemp cpu_thermal; do for dir in /sys/class/hwmon/hwmon*; do [ \"$(cat $dir/name)\" = $want ] && echo $dir/temp1_input && exit; done; done"]
        stdout: StdioCollector { onStreamFinished: { root.sensor = text.trim(); root.update(); } }
    }

    function update() {
        stat.reload(); mem.reload();
        const now = stat.text().split("\n", 1)[0].trim().split(/\s+/).slice(1, 9).map(Number);
        const idle = now[3] + now[4], total = now.reduce((a, b) => a + b, 0);
        if (last && total > last.total) {
            cpu = Math.max(0, Math.min(1, 1 - (idle - last.idle) / (total - last.total)));
            cpuHistory = [...cpuHistory, cpu].slice(-keep);
        }
        last = { idle: idle, total: total };

        const info = mem.text(), size = name => parseInt(info.match(new RegExp(name + ":\\s+(\\d+)"))?.[1]);
        const all = size("MemTotal"), free = size("MemAvailable");
        if (all > 0 && free >= 0) { memory = 1 - free / all; used = (all - free) * 1024; memoryHistory = [...memoryHistory, memory].slice(-keep); }

        if (sensor !== "") { temp.reload(); degrees = parseInt(temp.text()) / 1000; degreesHistory = [...degreesHistory, (degrees - 30) / 70].slice(-keep); }
    }
    Timer { interval: 2000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.update() }
}
