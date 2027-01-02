pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

// Speakers, microphones and the apps playing sound. Follows them only while `wanted`.
Singleton {
    id: root
    property bool wanted: false
    readonly property var nodes: Pipewire.nodes.values.filter(n => n.audio !== null)
    readonly property var outputs: nodes.filter(n => !n.isStream && n.isSink)
    readonly property var inputs: nodes.filter(n => !n.isStream && !n.isSink)
    readonly property var apps: nodes.filter(n => n.type === PwNodeType.AudioOutStream && n.name !== Ticks.node)
    PwObjectTracker { objects: root.wanted ? [...root.outputs, ...root.inputs, ...root.apps] : [] }

    function title(node) {
        if (!node) return "None";
        const name = node.name, words = node.description || node.nickname || name;
        if (/^bluez/.test(name)) return words;
        if (/hdmi/i.test(name + words)) return "Monitor";
        if (/analog|HiFi|Speaker/i.test(name + words) && /pci/.test(name)) return node.isSink ? "Speakers" : "Built-in microphone";
        return words;
    }
    function kind(node) { return /^bluez/.test(node.name) ? "Bluetooth" : /usb/.test(node.name) ? "USB" : /hdmi/i.test(node.name) ? "HDMI" : "Built in"; }
    function icon(node) { return /^bluez|headphone|headset/i.test(node.name + node.description) ? "headphones" : /hdmi/i.test(node.name) ? "monitor" : "volume"; }
    function appName(node) { const n = node.properties["application.name"] || node.description || node.name; return n.charAt(0).toUpperCase() + n.slice(1); }
    function appClass(node) { return node.properties["application.process.binary"] || node.properties["application.name"] || node.name; }

    function useOutput(node) { Pipewire.preferredDefaultAudioSink = node; }
    function useInput(node) { Pipewire.preferredDefaultAudioSource = node; }
    // Moves one app. PipeWire uses the serial as its number.
    function move(app, output) { Quickshell.execDetached(["pactl", "move-sink-input", String(app.properties["object.serial"]), output.name]); }
}
