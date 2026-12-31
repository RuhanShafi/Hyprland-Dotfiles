pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower

// Charge history, wear and the 80% limit, from UPower. Read when the battery popout opens.
Singleton {
    id: root
    readonly property var battery: UPower.devices.values.find(d => d.isLaptopBattery) ?? null
    readonly property string path: battery ? "/org/freedesktop/UPower/devices/battery_" + battery.nativePath.replace(/[^A-Za-z0-9_]/g, "_") : ""
    readonly property int hours: 8
    property var history: []           // { time, level, charging }, oldest first
    property real full: 0              // Wh it holds now
    property real design: 0            // Wh when new
    property int cycles: 0
    property bool limitPossible: false
    property bool limited: false
    property string problem: ""
    readonly property real health: design > 0 ? full / design : 0
    // When it last changed between battery and charger, or 0.
    readonly property double since: {
        for (let i = history.length - 1; i > 0; i--)
            if (history[i].charging !== history[i - 1].charging) return history[i].time;
        return 0;
    }

    function read() { if (path) { past.running = true; facts.running = true; } }
    function setLimit(on) { problem = ""; change.command = ["busctl", "--system", "call", "org.freedesktop.UPower", path, "org.freedesktop.UPower.Device", "EnableChargeThreshold", "b", String(on)]; change.running = true; }

    Process {
        id: past
        command: ["gdbus", "call", "--system", "-d", "org.freedesktop.UPower", "-o", root.path, "-m", "org.freedesktop.UPower.Device.GetHistory", "charge", String(root.hours * 3600), "120"]
        stdout: StdioCollector {
            onStreamFinished: root.history = (text.match(/\((?:uint32 )?\d+, [\d.]+, (?:uint32 )?\d+\)/g) ?? [])
                .map(p => p.match(/(\d+), ([\d.]+), (?:uint32 )?(\d+)\)/)).map(m => ({ time: m[1] * 1000, level: +m[2] / 100, charging: +m[3] !== 2, known: +m[3] !== 0 }))
                .filter(p => p.known && p.level > 0).sort((a, b) => a.time - b.time)
        }
    }
    Process {
        id: facts
        command: ["busctl", "--system", "get-property", "org.freedesktop.UPower", root.path, "org.freedesktop.UPower.Device", "EnergyFull", "EnergyFullDesign", "ChargeCycles", "ChargeThresholdSupported", "ChargeThresholdEnabled"]
        stdout: StdioCollector {
            onStreamFinished: {
                const v = text.trim().split("\n").map(l => l.split(" ")[1]);
                if (v.length < 5) return;
                root.full = +v[0]; root.design = +v[1]; root.cycles = +v[2]; root.limitPossible = v[3] === "true"; root.limited = v[4] === "true";
            }
        }
    }
    Process { id: change; onExited: code => { root.problem = code === 0 ? "" : "Could not change it"; facts.running = true; } }
}
