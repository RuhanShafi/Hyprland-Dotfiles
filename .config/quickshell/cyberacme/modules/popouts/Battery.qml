import QtQuick
import Quickshell
import qs.theme
import qs.config
import qs.components
import qs.services as S

// Charge, power mode, wear, and the way to the power screen.
Sections {
    id: root
    name: "battery"
    parts: ({ charge: charge, history: history, mode: mode, limit: limit, health: health, power: power })
    lacks: S.BatteryDetails.limitPossible ? [] : ["limit"]
    readonly property var b: S.BatteryDetails.battery
    readonly property var past: S.BatteryDetails.history
    Component.onCompleted: { S.BatteryDetails.read(); S.PowerMode.look(); }
    Timer { interval: 60000; repeat: true; running: true; onTriggered: S.BatteryDetails.read() }

    function span(seconds) { const m = Math.round(seconds / 60), h = Math.floor(m / 60); return h > 0 ? h + " h " + m % 60 + " min" : m + " min"; }
    readonly property int remaining: S.Power.charging ? b?.timeToFull ?? 0 : b?.timeToEmpty ?? 0
    readonly property string since: S.BatteryDetails.since > 0 ? " since " + Qt.formatTime(new Date(S.BatteryDetails.since), "H:mm") : ""

    Component {
        id: charge
        Item {
            id: box
            readonly property bool slim: width < 500
            readonly property real tx: slim ? 0 : 315
            readonly property real ty: slim ? 88 : 12
            implicitHeight: slim ? 168 : 90
            Label { x: -4; width: Math.min(300, box.width); role: "display"; font.pixelSize: S.Power.percent > 99 ? 74 : 86; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 40; text: S.Power.percent + "%"; color: S.Power.critical ? Theme.signal : Theme.bone }
            Label { x: box.tx - 1; y: box.ty; width: box.width - x; role: "display"; font.pixelSize: 23; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 15; text: root.remaining > 0 ? root.span(root.remaining) : S.Power.charging ? "Charging" : S.Power.plugged ? "Plugged in" : "On battery" }
            Label { x: box.tx; y: box.ty + 32; width: box.width - x; font.pixelSize: 14; color: Theme.quiet
                text: { const w = Math.abs(root.b?.changeRate ?? 0).toFixed(1) + " W"; return S.Power.charging ? (root.remaining > 0 ? "until full, " : "") + "taking " + w : S.Power.plugged ? "Not charging" : (root.remaining > 0 ? "left, " : "") + "using " + w; } }
            Label { x: box.tx; y: box.ty + 54; width: box.width - x; font.pixelSize: 14; text: (S.Power.plugged ? "On the charger" : "On battery") + root.since; color: Theme.quiet }
        }
    }
    Component {
        id: history
        Item {
            implicitHeight: 122
            // One column per slice of time, with each slice as it was then.
            DotChart {
                id: chart
                width: parent.width; height: 96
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
            Label { y: 36; visible: root.past.length < 2; font.pixelSize: 14; text: "No history yet"; color: Theme.quiet }
            Label { y: 104; visible: chart.start > 0; font.pixelSize: 14; text: Qt.formatTime(new Date(chart.start), "H:mm"); color: Theme.quiet }
            Label { anchors.horizontalCenter: parent.horizontalCenter; y: 104; font.pixelSize: 14; text: "Denser while on the charger"; color: Theme.quiet; visible: parent.width > 380 && chart.dense.includes(true) }
            Label { anchors.right: parent.right; y: 104; visible: chart.start > 0; font.pixelSize: 14; text: "Now"; color: Theme.quiet }
        }
    }
    Component {
        id: mode
        Item {
            id: box
            readonly property int across: width > 430 ? S.PowerMode.names.length : 1
            implicitHeight: 30 + choices.height
            Label { role: "display"; font.pixelSize: 18; text: "Power mode" }
            Grid {
                id: choices
                y: 30; spacing: 8; columns: box.across
                Repeater {
                    model: S.PowerMode.names.length
                    Choice {
                        required property int index
                        width: Math.floor((box.width - 8 * (box.across - 1)) / box.across); height: box.across > 1 ? 66 : 52
                        title: S.PowerMode.names[index] === "Full" ? "Full speed" : S.PowerMode.names[index]
                        detail: selected ? "In use" : ["Longest battery", "Everyday use", "Fastest, warmest"][index]
                        selected: S.PowerMode.current === index
                        enabled: S.PowerMode.ready; opacity: S.PowerMode.ready ? 1 : 0.4
                        onPressed: S.PowerMode.set(index)
                    }
                }
            }
        }
    }
    Component {
        id: limit
        Item {
            id: box
            readonly property bool slim: width < 440
            implicitHeight: slim ? note.y + note.height + 42 : 44
            Label { id: head; width: box.width - (box.slim ? 0 : 80); role: "display"; font.pixelSize: 17; wrapMode: Text.WordWrap; text: "Stop charging at 80%" }
            Label { id: note; y: head.height + 8; width: head.width; font.pixelSize: 14; wrapMode: Text.WordWrap; text: S.BatteryDetails.problem || "Slows wear if you are usually plugged in"; color: S.BatteryDetails.problem ? Theme.signal : Theme.quiet }
            Switch { x: box.slim ? 0 : box.width - width; y: box.slim ? note.y + note.height + 12 : 8; on: S.BatteryDetails.limited; onToggled: on => S.BatteryDetails.setLimit(on) }
        }
    }
    Component {
        id: health
        Item {
            id: box
            readonly property bool slim: width < 400
            implicitHeight: slim ? 62 + holds.height : 56
            Label { y: 2; role: "display"; font.pixelSize: 18; text: "Health" }
            SegmentBar { x: box.slim ? 0 : 110; y: box.slim ? 30 : 0; width: box.width - x - (box.slim ? 0 : 86); height: 24; count: Math.round(width / 11); value: S.BatteryDetails.health; empty: Theme.mix(Theme.signal, Theme.ink, 0.65) }
            Label { anchors.right: parent.right; y: 3; font.bold: true; text: Math.round(S.BatteryDetails.health * 100) + "%" }
            Label { id: holds; y: box.slim ? 62 : 40; width: box.width; wrapMode: Text.WordWrap; font.pixelSize: 14; color: Theme.quiet; text: "Holds " + Math.round(S.BatteryDetails.full) + " of " + Math.round(S.BatteryDetails.design) + " Wh" + (S.BatteryDetails.cycles > 0 ? " after " + S.BatteryDetails.cycles.toLocaleString(Qt.locale("en_AU"), "f", 0) + " charges" : "") }
        }
    }
    // Lock, sleep, log out, restart and shut down are all on the power screen.
    Component { id: power; Footer { implicitHeight: 48; inset: 24; text: "Power options"; onPressed: S.Session.show() } }
}
