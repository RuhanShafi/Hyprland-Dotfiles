import QtQuick
import Quickshell
import qs.theme
import qs.config
import qs.components
import qs.services as S

import Quickshell.Services.UPower

// Charge, power mode, wear and turning the computer off.
Item {
    id: root
    readonly property var b: S.BatteryDetails.battery
    readonly property var past: S.BatteryDetails.history
    implicitHeight: 646 - (S.BatteryDetails.limitPossible ? 0 : 72)
    Component.onCompleted: S.BatteryDetails.read()
    Timer { interval: 60000; repeat: true; running: true; onTriggered: S.BatteryDetails.read() }

    function span(seconds) { const m = Math.round(seconds / 60), h = Math.floor(m / 60); return h > 0 ? h + " h " + m % 60 + " min" : m + " min"; }
    readonly property int remaining: S.Power.charging ? b?.timeToFull ?? 0 : b?.timeToEmpty ?? 0
    readonly property string since: S.BatteryDetails.since > 0 ? " since " + Qt.formatTime(new Date(S.BatteryDetails.since), "H:mm") : ""

    Label { x: 20; y: 26; width: 300; role: "display"; font.pixelSize: S.Power.percent > 99 ? 74 : 86; text: S.Power.percent + "%"; color: S.Power.critical ? Theme.signal : Theme.bone }
    Label { x: 338; y: 38; width: 290; role: "display"; font.pixelSize: 23; text: root.remaining > 0 ? root.span(root.remaining) : S.Power.charging ? "Charging" : S.Power.plugged ? "Plugged in" : "On battery" }
    Label { x: 339; y: 70; width: 290; font.pixelSize: 14; color: Theme.quiet
        text: { const w = Math.abs(root.b?.changeRate ?? 0).toFixed(1) + " W"; return S.Power.charging ? (root.remaining > 0 ? "until full, " : "") + "taking " + w : S.Power.plugged ? "Not charging" : (root.remaining > 0 ? "left, " : "") + "using " + w; } }
    Label { x: 339; y: 92; width: 290; font.pixelSize: 14; text: (S.Power.plugged ? "On the charger" : "On battery") + root.since; color: Theme.quiet }

    // One column per slice of time, with each slice as it was then.
    DotChart {
        id: chart
        x: 24; y: 132; width: 594; height: 96
        readonly property double end: root.past[root.past.length - 1]?.time ?? 0
        readonly property double start: root.past[0]?.time ?? 0
        readonly property var slices: {
            const out = []; let i = 0;
            if (root.past.length < 2) return out;
            for (let n = 0; n < 99; n++) {
                const t = start + (end - start) * n / 98;
                while (i < root.past.length - 1 && root.past[i + 1].time <= t) i++;
                out.push(root.past[i]);
            }
            return out;
        }
        values: slices.map(s => s.level); dense: slices.map(s => s.charging)
    }
    Label { x: 24; y: 168; visible: root.past.length < 2; font.pixelSize: 14; text: "No history yet"; color: Theme.quiet }
    Label { x: 24; y: 236; visible: chart.start > 0; font.pixelSize: 14; text: Qt.formatTime(new Date(chart.start), "H:mm"); color: Theme.quiet }
    Label { anchors.horizontalCenter: parent.horizontalCenter; y: 236; font.pixelSize: 14; text: "Denser while on the charger"; color: Theme.quiet; visible: chart.dense.includes(true) }
    Label { anchors { right: parent.right; rightMargin: 24 } y: 236; visible: chart.start > 0; font.pixelSize: 14; text: "Now"; color: Theme.quiet }

    Label { x: 24; y: 268; role: "display"; font.pixelSize: 18; text: "Power mode" }
    Row {
        x: 24; y: 298; spacing: 8
        Repeater {
            model: S.PowerMode.names.length
            Choice {
                required property int index
                width: Math.floor((592 - 8 * (S.PowerMode.names.length - 1)) / S.PowerMode.names.length)
                title: S.PowerMode.names[index] === "Full" ? "Full speed" : S.PowerMode.names[index]
                detail: selected ? "In use" : ["Longest battery", "Everyday use", "Fastest, warmest"][index]
                selected: S.PowerMode.current === index
                onPressed: S.PowerMode.set(index)
            }
        }
    }
    Item {
        y: 378; width: root.width; height: 72; visible: S.BatteryDetails.limitPossible
        Label { x: 24; y: 12; role: "display"; font.pixelSize: 17; text: "Stop charging at 80%" }
        Label { x: 24; y: 38; font.pixelSize: 14; text: S.BatteryDetails.problem || "Slows wear if you are usually plugged in"; color: S.BatteryDetails.problem ? Theme.signal : Theme.quiet }
        Switch { anchors { right: parent.right; rightMargin: 24 } y: 20; on: S.BatteryDetails.limited; onToggled: on => S.BatteryDetails.setLimit(on) }
    }
    Item {
        y: S.BatteryDetails.limitPossible ? 450 : 378; width: root.width; height: 196
        Rectangle {
            y: 6; width: parent.width - 3; height: 88; color: Theme.panel
            Label { x: 24; y: 18; role: "display"; font.pixelSize: 18; text: "Health" }
            SegmentBar { x: 134; y: 16; width: 394; height: 24; count: 36; value: S.BatteryDetails.health; empty: Theme.mix(Theme.signal, Theme.ink, 0.65) }
            Label { anchors { right: parent.right; rightMargin: 21 } y: 19; font.bold: true; text: Math.round(S.BatteryDetails.health * 100) + "%" }
            Label { x: 24; y: 56; font.pixelSize: 14; color: Theme.quiet; text: "Holds " + Math.round(S.BatteryDetails.full) + " of " + Math.round(S.BatteryDetails.design) + " Wh" + (S.BatteryDetails.cycles > 0 ? " after " + S.BatteryDetails.cycles.toLocaleString(Qt.locale("en_AU"), "f", 0) + " charges" : "") }
        }
        // Restart and shut down need a second click within three seconds.
        Row {
            id: power
            x: 24; y: 106; spacing: 6
            property string sure: ""
            function run(name, command) { S.Popouts.close(); Quickshell.execDetached(command); }
            function twice(name, command) { if (sure === name) return run(name, command); sure = name; unsure.restart(); }
            Timer { id: unsure; interval: 3000; onTriggered: power.sure = "" }
            Press { width: 143; height: 66; stacked: true; icon: "lock"; text: "Lock"; onPressed: power.run("lock", ["sh", "-c", "exec ~/.config/hypr/hyprlock/cyberacme/lock.sh"]) }
            Press { width: 143; height: 66; stacked: true; icon: "clear-night"; text: "Sleep"; onPressed: power.run("sleep", ["systemctl", "suspend"]) }
            Press { width: 143; height: 66; stacked: true; icon: "repeat"; text: power.sure === "restart" ? "Click again" : "Restart"; selected: power.sure === "restart"; onPressed: power.twice("restart", ["systemctl", "reboot"]) }
            Press { width: 143; height: 66; stacked: true; icon: "shutdown"; text: power.sure === "off" ? "Click again" : "Shut down"; danger: true; onPressed: power.twice("off", ["systemctl", "poweroff"]) }
        }
    }
}
