import QtQuick
import Quickshell
import qs.theme
import qs.config
import qs.components
import qs.services as S

import Quickshell.Bluetooth

// The switch, what is connected, known devices and new ones.
Sections {
    id: root
    name: "bluetooth"
    parts: ({ switch: head, connected: cards, known: mine, fresh: others, manager: manager })
    gone: {
        const out = {};
        if (!on) for (const id of ["connected", "known", "fresh", "manager"]) out[id] = "Shows while Bluetooth is on";
        else { if (connected.length === 0) out.connected = "Shows while something is connected"; if (known.length === 0) out.known = "Shows once you have paired something"; }
        return out;
    }
    readonly property var adapter: S.BluetoothInfo.adapter
    readonly property bool on: S.BluetoothInfo.on
    readonly property var all: Bluetooth.devices.values
    readonly property var connected: S.BluetoothInfo.connected
    readonly property var known: all.filter(d => (d.paired || d.bonded) && !d.connected).sort((a, b) => a.name.localeCompare(b.name))
    // Devices without a real name only show an address, which helps nobody.
    readonly property var fresh: all.filter(d => !d.paired && !d.bonded && !d.connected && d.deviceName)
    // Looking for devices can disturb Bluetooth sound, so it only runs when asked, for 30 seconds.
    Timer { id: looking; interval: 30000; onTriggered: if (root.adapter) root.adapter.discovering = false }
    Component.onDestruction: if (looking.running && adapter) adapter.discovering = false

    property bool warning: false
    readonly property var controls: connected.filter(d => /mouse|keyboard|tablet/.test(d.icon))
    function flip() {
        if (on && controls.length > 0 && !warning) { warning = true; return; }
        warning = false; adapter.enabled = !on;
    }
    function icon(d) { return S.BluetoothInfo.icon(d); }

    component Row_: Rectangle {
        id: line
        property var d
        property bool isNew: false
        property string failed: ""
        readonly property bool busy: d !== null && (d.pairing || d.state === BluetoothDeviceState.Connecting)
        // Say so if nothing came of it.
        onBusyChanged: if (busy) failed = ""; else if (d && !d.connected && !d.paired === isNew) failed = isNew ? "Did not pair" : "Could not connect"
        readonly property bool slim: width < 440
        width: parent?.width ?? 0; height: 46; color: Theme.tile
        Glyph { x: 13; y: 12; width: 22; height: 22; name: line.d ? root.icon(line.d) : "bluetooth" }
        Label { x: 46; width: line.slim ? act.x - 92 : 170; anchors.verticalCenter: parent.verticalCenter; role: "display"; font.pixelSize: 15; text: line.d?.name ?? "" }
        Label { visible: !line.slim; x: 222; width: line.width - 382; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 13; text: line.busy ? "Connecting" : line.failed; color: line.failed && !line.busy ? Theme.signal : Theme.quiet }
        Press { anchors { right: act.left; rightMargin: 6; verticalCenter: parent.verticalCenter } visible: !line.isNew; width: 34; height: 32; base: Theme.tile; icon: "close"; onPressed: line.sure ? line.d.forget() : line.ask() }
        property bool sure: false
        function ask() { sure = true; doubt.restart(); failed = "Click again to forget"; }
        Timer { id: doubt; interval: 3000; onTriggered: { line.sure = false; line.failed = ""; } }
        Press { id: act; anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } width: 92; height: 32; size: 13; base: line.isNew ? Theme.bone : Theme.line
            text: line.busy ? "Cancel" : line.slim && line.sure ? "Sure?" : line.isNew ? "Pair" : "Connect"
            onPressed: line.busy ? (line.d.pairing ? line.d.cancelPair() : line.d.disconnect()) : line.isNew ? line.d.pair() : line.d.connect() }
    }
    component Rows: Flickable {
        property var devices: []
        property bool isNew: false
        id: rows
        width: parent?.width ?? 0; height: Math.min(4, devices.length) * 50; contentHeight: devices.length * 50; clip: true; interactive: contentHeight > height; boundsBehavior: Flickable.StopAtBounds
        Repeater { model: rows.devices.length; Row_ { required property int index; width: rows.width; y: index * 50; d: rows.devices[index] ?? null; isNew: rows.isNew } }
    }

    Component {
        id: head
        Item {
            id: box
            readonly property bool slim: width < 420
            implicitHeight: root.warning ? (slim ? 152 : 110) : 42
            Label { x: -2; width: box.width - 90; role: "display"; font.pixelSize: 32; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 15; text: "Bluetooth" }
            Switch { anchors { right: parent.right; rightMargin: box.slim ? 0 : 18 } y: 6; focus: true; on: root.on; enabled: root.adapter !== null; onToggled: root.flip() }
            Rectangle {
                visible: root.warning; y: 52; width: parent.width; height: box.slim ? 100 : 58; color: Theme.signal
                Label { x: 14; y: 11; width: box.slim ? box.width - 28 : box.width - 220; font { bold: true; pixelSize: 14 } wrapMode: Text.WordWrap; maximumLineCount: 2; color: Theme.ink; text: (root.controls[0]?.name ?? "A device") + " will stop working" }
                Press { x: box.slim ? 14 : box.width - 200; y: box.slim ? 58 : 12; width: 92; size: 13; base: Theme.ink; text: "Turn off"; onPressed: root.flip() }
                Press { x: box.slim ? 112 : box.width - 102; y: box.slim ? 58 : 12; width: 88; size: 13; base: Theme.ink; text: "Keep on"; onPressed: root.warning = false }
            }
        }
    }
    Component {
        id: cards
        Item {
            id: box
            readonly property bool slim: width < 380
            implicitHeight: list.height
            Column {
                id: list
                spacing: 8
                Repeater {
                    model: root.connected.length
                    Rectangle {
                        id: card
                        required property int index
                        readonly property var d: root.connected[index] ?? null
                        width: box.width; height: (d?.batteryAvailable ? 104 : 72) + (box.slim ? 44 : 0); color: Theme.acid
                        Glyph { x: 16; y: 18; width: 36; height: 36; name: card.d ? root.icon(card.d) : "bluetooth"; color: Theme.ink }
                        Label { x: 68; y: 24; width: box.slim ? card.width - 82 : card.width - 222; role: "display"; font.pixelSize: 22; minimumPixelSize: 14; fontSizeMode: Text.HorizontalFit; text: card.d?.name ?? ""; color: Theme.ink }
                        Press { x: box.slim ? 16 : card.width - 134; y: box.slim ? card.height - 48 : 17; width: 120; height: 36; base: Theme.ink; text: "Disconnect"; onPressed: card.d.disconnect() }
                        Label { x: 18; y: 72; visible: (card.d?.batteryAvailable ?? false) && card.width >= 300; font.pixelSize: 14; text: "Battery"; color: Theme.ink }
                        SegmentBar { x: card.width < 300 ? 18 : 94; y: 72; width: card.width - x - (card.width < 300 ? 66 : 178); height: 18; count: Math.round(width / 9); visible: card.d?.batteryAvailable ?? false; value: card.d?.battery ?? 0; color: Theme.ink; empty: Theme.mix(Theme.acid, Theme.ink, 0.22) }
                        Label { x: card.width < 300 ? card.width - 54 : card.width - 160; y: 72; visible: card.d?.batteryAvailable ?? false; font { bold: true; pixelSize: 14 } text: Math.round((card.d?.battery ?? 0) * 100) + "%"; color: Theme.ink }
                    }
                }
            }
        }
    }
    Component {
        id: mine
        Item {
            implicitHeight: list.height
            Column { id: list; width: parent.width; spacing: 8; Label { role: "display"; font.pixelSize: 17; text: "My devices" } Rows { devices: root.known } }
        }
    }
    Component {
        id: others
        Item {
            id: box
            implicitHeight: list.height
            Column {
                id: list
                width: parent.width; spacing: 8
                Item {
                    width: parent.width; height: 38
                    Label { anchors.verticalCenter: parent.verticalCenter; role: "display"; font.pixelSize: 17; text: "New devices" }
                    Row {
                        x: 146; anchors.verticalCenter: parent.verticalCenter; spacing: 4; visible: (root.adapter?.discovering ?? false) && box.width > 440
                        property int at: 0
                        Timer { interval: 110; repeat: true; running: parent.visible; onTriggered: parent.at = (parent.at + 1) % 24 }
                        Repeater { model: 20; Rectangle { required property int index; readonly property int behind: parent.at - index; width: 6; height: 16; color: behind >= 0 && behind < 4 ? Theme.acid : Theme.tile } }
                    }
                    Press { anchors { right: parent.right; rightMargin: 8 } width: 92; text: root.adapter?.discovering ? "Stop" : "Look"
                        onPressed: { const start = !root.adapter.discovering; root.adapter.discovering = start; if (start) looking.restart(); else looking.stop(); } }
                }
                Rows { visible: root.fresh.length > 0; devices: root.fresh; isNew: true }
            }
        }
    }
    Component {
        id: manager
        Press {
            id: link
            implicitHeight: 34; bare: true; base: "transparent"; onPressed: { Quickshell.execDetached(["blueman-manager"]); S.Popouts.close(); }
            Label { x: link.lit ? 10 : 0; width: parent.width - 2 * x; anchors.verticalCenter: parent.verticalCenter; font { bold: true; pixelSize: 13 } color: link.front; text: link.width > 420 ? "A device that needs a PIN? Open Bluetooth manager" : link.width > 220 ? "Open Bluetooth manager" : "More settings" }
        }
    }
}
