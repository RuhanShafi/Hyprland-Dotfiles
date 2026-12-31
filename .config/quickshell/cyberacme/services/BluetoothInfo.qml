pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Bluetooth

Singleton {
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool present: adapter !== null
    readonly property bool on: adapter?.enabled ?? false
    readonly property var connected: Bluetooth.devices.values.filter(device => device.connected)
}
