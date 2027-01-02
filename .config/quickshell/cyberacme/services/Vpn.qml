pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Whether traffic can go through a VPN: an interface of one that has an address. Only looks while the network widget shows it.
Singleton {
    id: root
    property bool on: false
    readonly property bool wanted: Widgets.get("network", "vpn")
    onWantedChanged: if (!wanted) on = false
    Timer { interval: 8000; repeat: true; triggeredOnStart: true; running: root.wanted; onTriggered: look.running = true }
    Process {
        id: look
        command: ["ip", "-o", "-4", "address", "show", "up"]
        stdout: StdioCollector { onStreamFinished: root.on = root.wanted && text.split("\n").some(l => /^\d+: (tun|wg|tailscale|ppp|proton|nordlynx|mullvad)/.test(l)) }
    }
}
