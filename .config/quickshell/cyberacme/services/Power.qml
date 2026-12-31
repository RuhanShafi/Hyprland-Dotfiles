pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.UPower
import qs.config

Singleton {
    readonly property var device: UPower.displayDevice
    readonly property bool present: (device?.ready ?? false) && device.isLaptopBattery
    readonly property real level: present ? device.percentage : 0
    readonly property int percent: Math.round(level * 100)
    readonly property bool plugged: present && !UPower.onBattery
    readonly property bool charging: present && device.state === UPowerDeviceState.Charging
    readonly property bool critical: present && !plugged && percent <= Config.battery.critical
}
