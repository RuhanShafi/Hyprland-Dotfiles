pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking

// The connection in use and how fast it is moving, in bytes a second.
Singleton {
    id: root
    readonly property int keep: 14     // samples on the bar
    readonly property int minute: 30   // samples kept, one every two seconds
    readonly property var devices: Networking.devices.values
    readonly property var wired: devices.find(d => d.connected && d.type === DeviceType.Wired) ?? null
    readonly property var wireless: devices.find(d => d.connected && d.type === DeviceType.Wifi) ?? null
    readonly property var device: wired ?? wireless
    readonly property bool online: device !== null
    readonly property bool isWired: wired !== null
    readonly property var access: wired ? null : wireless?.networks.values.find(n => n.connected) ?? null
    readonly property string name: access?.name ?? (isWired ? "Wired" : "")
    readonly property int signal: access ? Math.round(access.signalStrength * 100) : 0

    property real up: 0
    property real down: 0
    property var upHistory: []
    property var downHistory: []
    property var last: null

    function short(bytes) {
        if (bytes < 1000) return "0K";
        if (bytes < 999500) return Math.round(bytes / 1000) + "K";
        if (bytes < 9950000) return (bytes / 1e6).toFixed(1) + "M";
        return bytes < 999.5e6 ? Math.round(bytes / 1e6) + "M" : (bytes / 1e9).toFixed(1) + "G";
    }
    // Speeds vary hugely, so the bars use a log scale: 1 KB/s is empty and 100 MB/s is full.
    function height(bytes) { return bytes < 1000 ? 0 : Math.min(1, Math.log10(bytes / 1000) / 5); }

    FileView { id: counters; path: "/proc/net/dev"; blockAllReads: true }
    Timer {
        interval: 2000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: {
            counters.reload();
            const line = root.device ? counters.text().split("\n").find(l => l.trim().startsWith(root.device.name + ":")) : null;
            if (!line) { root.up = root.down = 0; root.last = null; return; }
            const n = line.split(":")[1].trim().split(/\s+/).map(Number), now = Date.now();
            // Skip a sample after a device change or a reset counter.
            if (root.last?.name === root.device.name && n[0] >= root.last.down && n[8] >= root.last.up && now > root.last.time) {
                const seconds = (now - root.last.time) / 1000;
                root.down = (n[0] - root.last.down) / seconds; root.up = (n[8] - root.last.up) / seconds;
                root.downHistory = [...root.downHistory, root.height(root.down)].slice(-root.minute);
                root.upHistory = [...root.upHistory, root.height(root.up)].slice(-root.minute);
            }
            root.last = { name: root.device.name, down: n[0], up: n[8], time: now };
        }
    }
}
