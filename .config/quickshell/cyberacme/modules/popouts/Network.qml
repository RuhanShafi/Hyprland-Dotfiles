import QtQuick
import Quickshell
import qs.theme
import qs.config
import qs.components
import qs.services as S

// The connection, networks nearby and the network switches.
Item {
    id: root
    readonly property var net: S.NetworkDetails
    readonly property var fresh: net.nearby.map(n => n.name)
    property var names: []
    property string asking: ""         // the network waiting for a password
    readonly property int listY: 264
    readonly property int rowsHeight: names.length * 46 + (asking ? 54 : 0)
    readonly property int listHeight: !net.wifi || !net.wifiOn ? 0 : names.length === 0 ? 42 : Math.min(5 * 46 + 54, rowsHeight)
    readonly property int restY: listY + listHeight + 12
    implicitHeight: restY + 236
    Component.onCompleted: { net.wanted = true; arrange(); }
    Component.onDestruction: net.wanted = false

    // The order holds still under the pointer and while you type, so nothing moves as you click it.
    function arrange() {
        if (still.hovered || asking) {
            const kept = names.filter(n => fresh.includes(n) || n === asking);
            names = [...kept, ...fresh.filter(n => !kept.includes(n))];
        } else names = fresh;
    }
    onFreshChanged: arrange()
    onAskingChanged: if (!asking) arrange()

    function big(bytes) { return bytes >= 999500 ? (bytes / 1e6).toFixed(1) + " MB/s" : Math.round(bytes / 1000) + " KB/s"; }
    function pick(n) {
        if (n.connected || net.joining) return;
        const lock = net.lock(n);
        if (lock === "other" && !n.known) { Quickshell.execDetached(["nm-connection-editor"]); S.Popouts.close(); }
        else if (lock === "password" && (!n.known || net.failed === n.name)) asking = asking === n.name ? "" : n.name;
        else { asking = ""; net.join(n, ""); }
    }

    Label { x: 24; y: 22; width: 330; role: "display"; font.pixelSize: 40; minimumPixelSize: 20; fontSizeMode: Text.HorizontalFit; text: S.Network.online ? S.Network.name : net.plane ? "Aeroplane mode" : "Offline" }
    Label { anchors { right: parent.right; rightMargin: 24 } y: 26; font.pixelSize: 14; text: !S.Network.online ? "" : S.Network.isWired ? "Cable" : (net.band ? net.band + ", " : "") + "signal " + S.Network.signal + "%" }
    Label { anchors { right: parent.right; rightMargin: 24 } y: 50; font.pixelSize: 14; text: S.Network.online ? net.address : ""; color: Theme.quiet }

    // The last minute: download above the line, upload below it.
    Repeater {
        model: S.Network.minute
        Item {
            required property int index
            readonly property int at: S.Network.downHistory.length - S.Network.minute + index
            x: 24 + index * 18.5; y: 144
            Rectangle { y: -height; width: 14; height: Math.max(3, Math.round((S.Network.downHistory[parent.at] ?? 0) * 56)); color: Theme.bone }
            Rectangle { y: 4; width: 14; height: Math.max(3, Math.round((S.Network.upHistory[parent.at] ?? 0) * 26)); color: Theme.quiet }
        }
    }
    Glyph { x: 24; y: 187; width: 18; height: 18; name: "download" }
    Label { x: 48; y: 185; role: "display"; font.pixelSize: 18; text: root.big(S.Network.down) }
    Glyph { x: 210; y: 187; width: 18; height: 18; name: "upload"; color: Theme.quiet }
    Label { x: 234; y: 185; role: "display"; font.pixelSize: 18; text: root.big(S.Network.up); color: Theme.quiet }
    Label { anchors { right: parent.right; rightMargin: 24 } y: 187; font.pixelSize: 14; text: "Last minute"; color: Theme.quiet }
    Rectangle { x: 24; y: 216; width: root.width - 48; height: 1; color: Theme.line }

    Label { x: 24; y: 231; role: "display"; font.pixelSize: 18; text: "Wi-Fi" }
    Switch { x: 92; y: 228; focus: true; on: net.wifiOn; enabled: net.wifi !== null && !net.blocked && !net.plane; onToggled: on => net.setWifi(on) }
    Label { x: 160; y: 233; font.pixelSize: 14; color: Theme.quiet; text: !net.wifi ? "No Wi-Fi card found" : net.blocked ? "Turned off by a switch or key" : net.wifiOn ? "" : "Off" }

    Label { x: 24; y: root.listY + 12; visible: root.listHeight > 0 && root.names.length === 0; font.pixelSize: 14; text: net.scanning ? "Looking for networks" : "Nothing nearby"; color: Theme.quiet }
    Flickable {
        id: list
        x: 16; y: root.listY; width: root.width - 32; height: root.listHeight; contentHeight: root.rowsHeight
        visible: root.names.length > 0 && root.listHeight > 0
        clip: true; interactive: contentHeight > height; boundsBehavior: Flickable.StopAtBounds
        HoverHandler { id: still; onHoveredChanged: if (!hovered) root.arrange() }
        Column {
            spacing: 4
            Repeater {
                model: root.names.length
                Rectangle {
                    id: row
                    required property int index
                    readonly property string name: root.names[index] ?? ""
                    readonly property var n: root.net.nearby.find(x => x.name === name) ?? null
                    readonly property bool here: n?.connected ?? false
                    readonly property bool asks: root.asking === name && name !== ""
                    readonly property bool joining: root.net.joining === name && name !== ""
                    readonly property bool bad: root.net.failed === name && name !== ""
                    readonly property color front: here || main.lit ? Theme.ink : Theme.bone
                    property bool sure: false
                    Timer { id: doubt; interval: 3000; onTriggered: row.sure = false }
                    width: list.width; height: asks ? 96 : 42; color: here ? Theme.acid : Theme.tile

                    Press {
                        id: main
                        width: parent.width; height: 42; bare: true; base: "transparent"
                        enabled: !row.here && row.n !== null
                        color: lit ? Theme.bone : "transparent"
                        onPressed: root.pick(row.n)
                    }
                    Signal { x: 12; y: 10; value: row.n?.signalStrength ?? 0; color: row.front; empty: row.here ? Theme.mix(Theme.acid, Theme.ink, 0.3) : main.lit ? Theme.steel : Theme.dim }
                    Label { x: 68; y: 11; width: 250; role: "display"; font.pixelSize: 16; text: row.name; color: row.front }
                    Label {
                        anchors { right: parent.right; rightMargin: actions.visible ? actions.width + 18 : 14 } y: 12; font.pixelSize: 14
                        color: row.here || main.lit ? Theme.ink : row.bad ? Theme.signal : Theme.quiet
                        text: !row.n ? "Out of range" : row.joining ? "Connecting" : row.bad ? root.net.why : row.sure ? "Click again" : row.here ? "Connected" : row.n.known ? "Saved"
                            : ({ open: "Open, not private", password: "Password needed", other: "Work or school" })[root.net.lock(row.n)]
                    }
                    Row {
                        id: actions
                        anchors { right: parent.right; rightMargin: 6 } y: 6; spacing: 6
                        visible: over.hovered && row.n !== null && row.n.known && !row.joining
                        Press { width: 82; height: 30; size: 13; base: Theme.ink; text: "Forget"; onPressed: { if (row.sure) { row.sure = false; row.n.forget(); } else { row.sure = true; doubt.restart(); } } }
                        Press { visible: row.here; width: 104; height: 30; size: 13; base: Theme.ink; text: "Disconnect"; onPressed: row.n.disconnect() }
                    }
                    HoverHandler { id: over }

                    // What you typed stays if it fails, and goes when the popout closes.
                    Rectangle {
                        x: 12; y: 46; width: parent.width - 116; height: 40; visible: row.asks; color: Theme.bone
                        TextInput {
                            id: password
                            anchors { fill: parent; leftMargin: 14; rightMargin: 70 }
                            verticalAlignment: TextInput.AlignVCenter; clip: true; maximumLength: 64
                            echoMode: eye.on ? TextInput.Normal : TextInput.Password; passwordCharacter: "■"
                            inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
                            font { family: Theme.mono; pixelSize: 15; bold: true } color: Theme.ink; selectionColor: Theme.acid; selectedTextColor: Theme.ink
                            readonly property bool good: text.length >= 8
                            function send() { if (good && row.n && !root.net.joining) root.net.join(row.n, text); }
                            onAccepted: send()
                            Keys.onEscapePressed: root.asking = ""
                            onVisibleChanged: if (visible) forceActiveFocus(); else text = ""
                        }
                        Label { x: 14; anchors.verticalCenter: parent.verticalCenter; visible: password.text === ""; font.pixelSize: 14; text: "Password, at least 8 characters"; color: Theme.dim }
                        Press { id: eye; property bool on: false; anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter } width: 58; height: 32; size: 13; text: on ? "Hide" : "Show"; onPressed: on = !on }
                    }
                    Press { anchors { right: parent.right; rightMargin: 12 } y: 46; width: 86; height: 40; visible: row.asks; selected: enabled; enabled: password.good && row.n !== null && !row.joining; text: row.joining ? "Joining" : "Join"; onPressed: password.send() }
                }
            }
        }
    }
    Connections { target: root.net; function onJoiningChanged() { if (root.net.joining === "" && root.net.failed === "") root.asking = ""; } }

    Rectangle { x: 24; y: root.restY; width: root.width - 48; height: 1; color: Theme.line }
    component Tile: Rectangle {
        id: tile
        property string title
        property string words
        property string icon
        property alias on: knob.on
        property bool usable: true
        property bool warn: false
        signal flipped(bool on)
        width: 270; height: 58; color: warn ? Theme.signal : Theme.tile
        Glyph { x: 14; y: 18; width: 22; height: 22; name: tile.icon; color: tile.warn ? Theme.ink : tile.usable ? Theme.bone : Theme.quiet }
        Label { x: 48; y: 11; width: 150; role: "display"; font.pixelSize: 15; text: tile.title; color: tile.warn ? Theme.ink : tile.usable ? Theme.bone : Theme.quiet }
        Label { x: 48; y: 33; width: 152; font.pixelSize: 13; text: tile.words; color: tile.warn ? Theme.ink : Theme.quiet }
        Switch { id: knob; anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } enabled: tile.usable; onToggled: on => tile.flipped(on) }
    }
    Grid {
        x: 24; y: root.restY + 14; columns: 2; spacing: 12; rowSpacing: 8
        Tile {
            title: "Tailscale"; icon: "vpn"; usable: net.tailscale !== "" && net.tailscale !== "NeedsLogin" && net.busy === ""; on: net.tailscale === "Running"
            words: net.busy === "tailscale" ? "Working" : ({ "": "Not available", Running: "Connected", NeedsLogin: "Sign in first", Starting: "Starting" })[net.tailscale] ?? "Private network"
            onFlipped: on => net.setTailscale(on)
        }
        Tile {
            title: "Hotspot"; icon: "wifi"; usable: net.wifi !== null && net.wifiOn && net.busy === ""; on: net.hotspot; warn: net.sure === "hotspot"
            words: net.busy === "hotspot" ? "Working" : net.hotspot ? net.hotspotName : warn ? "Ends your Wi-Fi" : "Share by Wi-Fi"
            onFlipped: on => net.setHotspot(on)
        }
        Tile {
            title: "Wired"; icon: "ethernet"; usable: net.cable?.hasLink ?? false; on: net.cable?.connected ?? false
            words: !net.cable ? "No port in use" : !net.cable.hasLink ? "No cable" : net.cable.connected ? (net.cable.linkSpeed > 0 ? net.cable.linkSpeed + " Mb/s" : "Connected") : "Cable plugged in"
            onFlipped: on => net.setCable(on)
        }
        Tile {
            title: "Aeroplane"; icon: "wifi-off"; usable: net.busy === ""; on: net.plane; warn: net.sure === "plane"
            words: warn ? "Click again" : net.plane ? "Radios are off" : "Off"
            onFlipped: on => net.setPlane(on)
        }
    }
    Label {
        x: 24; y: root.restY + 156; width: root.width - 48; font.pixelSize: 14
        color: net.problem ? Theme.signal : net.hotspot ? Theme.bone : Theme.quiet
        text: net.problem || (net.hotspot && net.hotspotKey ? "Hotspot password: " + net.hotspotKey
            : [net.speed && !S.Network.isWired ? "Speed " + net.speed : "", net.router ? "Router " + net.router : "", net.dns ? "DNS " + net.dns : ""].filter(t => t).join("    "))
    }
    Footer { x: 28; y: root.restY + 188; width: root.width - 31; height: 45; inset: 2; text: "Edit connections"; onPressed: { Quickshell.execDetached(["nm-connection-editor"]); S.Popouts.close(); } }
}
