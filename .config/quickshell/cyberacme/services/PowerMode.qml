pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.UPower

Singleton {
    readonly property var modes: PowerProfiles.hasPerformanceProfile
        ? [PowerProfile.PowerSaver, PowerProfile.Balanced, PowerProfile.Performance] : [PowerProfile.PowerSaver, PowerProfile.Balanced]
    readonly property var names: ["Quiet", "Balanced", "Full"].slice(0, modes.length)
    readonly property int current: modes.indexOf(PowerProfiles.profile)
    function set(index) { PowerProfiles.profile = modes[index]; }
    function next() { set((current + 1) % modes.length); }
}
