pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Bluetooth

Singleton {
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool present: adapter !== null
    readonly property bool on: adapter?.enabled ?? false
    readonly property var connected: Bluetooth.devices.values.filter(device => device.connected)
    // Those that say how full they are.
    readonly property var charged: connected.filter(device => device.batteryAvailable)
    function icon(device) {
        const i = device.icon;
        return /mouse/.test(i) ? "mouse" : /keyboard/.test(i) ? "keyboard" : /gaming/.test(i) ? "controller" : /head|audio/.test(i) ? "headphones" : /phone|computer|display/.test(i) ? "monitor" : "bluetooth";
    }
}
