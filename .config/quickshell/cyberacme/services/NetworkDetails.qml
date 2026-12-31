pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking as Nm

// Joining networks, and the switches in the network popout. Reads only while `wanted`.
// Passwords go straight to NetworkManager over D-Bus: never saved here, logged or put in a command.
Singleton {
    id: root
    property bool wanted: false
    readonly property var wifi: Network.devices.find(d => d.type === Nm.DeviceType.Wifi) ?? null
    readonly property var cable: Network.devices.find(d => d.type === Nm.DeviceType.Wired) ?? null
    readonly property bool wifiOn: Nm.Networking.wifiEnabled
    readonly property bool blocked: !Nm.Networking.wifiHardwareEnabled

    onWantedChanged: {
        if (wanted) { read(); scan(); return; }
        if (wifi) wifi.scannerEnabled = false;
        problem = ""; sure = "";
    }
    onWifiOnChanged: if (wanted && wifiOn) scan()

    // Nearby networks, one entry for each name: the connected one, then saved ones, then by strength.
    readonly property var nearby: {
        const best = {};
        for (const n of wifi?.networks.values ?? [])
            if (n.name && (n.connected || n.signalStrength > 0) && !(best[n.name]?.connected) && (n.connected || !(best[n.name]?.signalStrength > n.signalStrength))) best[n.name] = n;
        return Object.values(best).sort((a, b) => b.connected - a.connected || b.known - a.known || b.signalStrength - a.signalStrength);
    }
    readonly property bool scanning: wifi?.scannerEnabled ?? false
    // Stays on while the popout is open: networks leave the list as soon as it stops.
    function scan() { if (wifi && wifiOn) wifi.scannerEnabled = true; }
    function setWifi(on) { Nm.Networking.wifiEnabled = on; }

    // How a network is protected: "open", "password", or "other" for work and school logins.
    function lock(n) {
        const s = n.security;
        if (s === Nm.WifiSecurityType.Open || s === Nm.WifiSecurityType.Owe) return "open";
        return [Nm.WifiSecurityType.WpaPsk, Nm.WifiSecurityType.Wpa2Psk, Nm.WifiSecurityType.Sae].includes(s) ? "password" : "other";
    }

    // The latest attempt to join.
    property string joining: ""
    property bool isNew: false         // not saved before this attempt
    property string failed: ""         // name of the network that did not work
    property string why: ""
    property var target: null
    function join(n, password) {
        failed = ""; why = ""; joining = n.name; isNew = !n.known; target = n;
        slow.restart();
        if (password) n.connectWithPsk(password); else n.connect();
    }
    function fail(reason) {
        if (joining === "") return;
        failed = joining; joining = ""; slow.stop(); why = reason;
        // A new network that never worked is not kept.
        if (isNew && target?.known) target.forget();
        target = null;
    }
    Connections {
        target: root.target
        function onConnectionFailed(reason) {
            root.fail(reason === Nm.ConnectionFailReason.NoSecrets || reason === Nm.ConnectionFailReason.WifiAuthTimeout ? "Wrong password"
                : reason === Nm.ConnectionFailReason.WifiNetworkLost ? "Out of range" : "Could not connect");
        }
        function onConnectedChanged() { if (root.target?.connected) { root.joining = ""; root.target = null; slow.stop(); reread.restart(); } }
    }
    Timer { id: slow; interval: 45000; onTriggered: root.fail("No answer") }

    // Details of the connection in use, and the switches.
    property string address: ""
    property string router: ""
    property string dns: ""
    property string band: ""
    property string speed: ""
    property string tailscale: ""      // "", Running, Stopped, NeedsLogin…
    property bool plane: false
    property bool hotspot: false
    property bool hotspotSaved: false
    property string hotspotName: ""
    property string hotspotKey: ""
    property string problem: ""
    property string busy: ""           // the switch being changed

    function read() { if (!facts.running) facts.running = true; }
    Timer { interval: 5000; repeat: true; running: root.wanted; onTriggered: root.read() }
    Timer { id: reread; interval: 800; onTriggered: root.read() }
    readonly property string device: Network.device?.name ?? ""
    onDeviceChanged: if (wanted) reread.restart()
    // Each line is a name, a tab and a value. The hotspot's password is only asked for while it is on.
    Process {
        id: facts
        command: ["sh", "-c", `
            say() { printf '%s\\t%s\\n' "$1" "$2"; }
            if [ -n "$1" ]; then
                say address "$(nmcli -g IP4.ADDRESS device show "$1" | head -n1 | sed 's/ |.*//; s,/.*,,')"
                say router "$(nmcli -g IP4.GATEWAY device show "$1" | head -n1)"
                say dns "$(nmcli -g IP4.DNS device show "$1" | head -n1 | sed 's/ |.*//')"
            fi
            say link "$(nmcli -t -f ACTIVE,FREQ,RATE device wifi list --rescan no 2>/dev/null | grep ^yes: | head -n1)"
            command -v tailscale >/dev/null && say tailscale "$(tailscale status --json 2>/dev/null | sed -n 's/.*"BackendState": "\\(.*\\)".*/\\1/p')"
            say blocks "$(rfkill -n -o SOFT | tr '\\n' ' ')"
            say saved "$(nmcli -t -f NAME connection show | grep -cx Hotspot)"
            if nmcli -t -f NAME connection show --active | grep -qx Hotspot; then
                say hotspot 1
                say ssid "$(nmcli -g 802-11-wireless.ssid connection show Hotspot)"
                say key "$(nmcli -s -g 802-11-wireless-security.psk connection show Hotspot)"
            fi`, "sh", root.device]
        stdout: StdioCollector {
            onStreamFinished: {
                const v = {};
                for (const line of text.split("\n")) { const at = line.indexOf("\t"); if (at > 0) v[line.slice(0, at)] = line.slice(at + 1); }
                const link = (v.link ?? "").split(":"), mhz = parseInt(link[1]), blocks = (v.blocks ?? "").trim().split(/\s+/);
                root.address = v.address ?? ""; root.router = v.router ?? ""; root.dns = v.dns ?? "";
                root.band = mhz >= 5925 ? "6 GHz" : mhz >= 4900 ? "5 GHz" : mhz > 0 ? "2.4 GHz" : "";
                root.speed = (link[2] ?? "").replace("Mbit/s", "Mb/s");
                root.tailscale = v.tailscale ?? "";
                root.plane = blocks[0] !== "" && blocks.every(b => b === "blocked");
                root.hotspotSaved = +v.saved > 0; root.hotspot = v.hotspot === "1";
                root.hotspotName = v.ssid ?? ""; root.hotspotKey = v.key ?? "";
            }
        }
    }

    Process {
        id: change
        stderr: StdioCollector { id: complaint }
        onExited: code => {
            root.problem = code === 0 ? "" : ({ tailscale: "Tailscale: ", hotspot: "Hotspot: ", plane: "Aeroplane mode: " })[root.busy] + (complaint.text.trim().split("\n")[0].replace(/^Error: /, "").slice(0, 80) || "that did not work");
            root.busy = ""; reread.restart();
        }
    }
    function run(name, command) { if (change.running) return; problem = ""; busy = name; change.command = command; change.running = true; }
    function setTailscale(on) { run("tailscale", on ? ["tailscale", "up", "--timeout=15s"] : ["tailscale", "down"]); }

    // These two cut you off, so they ask for a second click.
    property string sure: ""
    Timer { id: unsure; interval: 4000; onTriggered: root.sure = "" }
    function certain(name) { if (sure === name) { sure = ""; return true; } sure = name; unsure.restart(); return false; }
    function setHotspot(on) {
        if (!on) return run("hotspot", ["nmcli", "connection", "down", "id", "Hotspot"]);
        // The Wi-Fi card cannot do both.
        if (Network.wireless && !certain("hotspot")) return;
        run("hotspot", hotspotSaved ? ["nmcli", "connection", "up", "id", "Hotspot"] : ["nmcli", "device", "wifi", "hotspot", "ifname", wifi.name, "con-name", "Hotspot"]);
    }
    function setPlane(on) {
        if (on && !certain("plane")) return;
        run("plane", ["rfkill", on ? "block" : "unblock", "all"]);
    }
    function setCable(on) { if (on) cable?.network?.connect(); else cable?.disconnect(); }
}
