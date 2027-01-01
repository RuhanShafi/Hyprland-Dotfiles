pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower

// The power mode, from power-profiles-daemon. Asking for PowerProfiles before that runs starts it, and stops the whole
// shell until it has. At boot it waits for Docker, which waits for the network, so that took as long as the Wi-Fi did.
// So nothing here touches PowerProfiles until it is there.
Singleton {
    id: root
    property bool there: false
    property bool ready: false         // and it has said which mode it is in
    readonly property var modes: there && PowerProfiles.hasPerformanceProfile
        ? [PowerProfile.PowerSaver, PowerProfile.Balanced, PowerProfile.Performance] : [PowerProfile.PowerSaver, PowerProfile.Balanced]
    readonly property var names: ["Quiet", "Balanced", "Full"].slice(0, modes.length)
    readonly property int profile: there ? modes.indexOf(PowerProfiles.profile) : -1
    readonly property int current: ready ? profile : -1
    function set(index) { if (ready) PowerProfiles.profile = modes[index]; }
    function next() { set((current + 1) % modes.length); }

    // Only waits for it, without starting it.
    function look() { if (!there) wait.running = true; }
    Component.onCompleted: look()
    Process { id: wait; command: ["gdbus", "wait", "--system", "--timeout", "600", "org.freedesktop.UPower.PowerProfiles"]; onExited: code => { if (code === 0) { root.there = true; settle.start(); } } }
    Timer { id: settle; interval: 600; onTriggered: root.ready = true }
}
