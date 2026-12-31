import QtQuick
import Quickshell
import qs.theme
import qs.config
import qs.components
import qs.services as S

import Quickshell.Bluetooth

// The switch, what is connected, known devices and new ones.
Item {
    id: root
    readonly property var adapter: S.BluetoothInfo.adapter
    readonly property bool on: S.BluetoothInfo.on
    readonly property var all: Bluetooth.devices.values
    readonly property var connected: S.BluetoothInfo.connected
    readonly property var known: all.filter(d => (d.paired || d.bonded) && !d.connected).sort((a, b) => a.name.localeCompare(b.name))
    // Devices without a real name only show an address, which helps nobody.
    readonly property var fresh: all.filter(d => !d.paired && !d.bonded && !d.connected && d.deviceName)
    implicitHeight: 92 + (on ? list.height + 24 : warning ? 60 : 0)
    // Looking for devices can disturb Bluetooth sound, so it only runs when asked, for 30 seconds.
    Timer { id: looking; interval: 30000; onTriggered: if (root.adapter) root.adapter.discovering = false }
    Component.onDestruction: if (looking.running && adapter) adapter.discovering = false

    property bool warning: false
    readonly property var controls: connected.filter(d => /mouse|keyboard|tablet/.test(d.icon))
    function flip() {
        if (on && controls.length > 0 && !warning) { warning = true; return; }
        warning = false; adapter.enabled = !on;
    }
    function icon(d) {
        const i = d.icon;
        return /mouse/.test(i) ? "mouse" : /keyboard/.test(i) ? "keyboard" : /gaming/.test(i) ? "controller" : /head|audio/.test(i) ? "headphones" : /phone|computer|display/.test(i) ? "monitor" : "bluetooth";
    }

    Label { x: 22; y: 28; role: "display"; font.pixelSize: 32; text: "Bluetooth" }
    Switch { anchors { right: parent.right; rightMargin: 42 } y: 34; focus: true; on: root.on; enabled: root.adapter !== null; onToggled: root.flip() }

    Column {
        id: list
        x: 24; y: 88; width: 512; spacing: 8; visible: root.on
        Rectangle {
            visible: root.warning; width: parent.width; height: 58; color: Theme.signal
            Label { x: 14; y: 11; width: 330; font { bold: true; pixelSize: 14 } wrapMode: Text.WordWrap; maximumLineCount: 2; color: Theme.ink; text: (root.controls[0]?.name ?? "A device") + " will stop working" }
            Press { x: 312; y: 12; width: 92; size: 13; base: Theme.ink; text: "Turn off"; onPressed: root.flip() }
            Press { x: 410; y: 12; width: 88; size: 13; base: Theme.ink; text: "Keep on"; onPressed: root.warning = false }
        }
        Repeater {
            model: root.connected.length
            Rectangle {
                id: card
                required property int index
                readonly property var d: root.connected[index] ?? null
                width: 512; height: d?.batteryAvailable ? 104 : 72; color: Theme.acid
                Glyph { x: 16; y: 18; width: 36; height: 36; name: card.d ? root.icon(card.d) : "bluetooth"; color: Theme.ink }
                Label { x: 68; y: 24; width: 290; role: "display"; font.pixelSize: 22; minimumPixelSize: 14; fontSizeMode: Text.HorizontalFit; text: card.d?.name ?? ""; color: Theme.ink }
                Press { x: 378; y: 17; width: 120; height: 36; base: Theme.ink; text: "Disconnect"; onPressed: card.d.disconnect() }
                Label { x: 18; y: 72; visible: card.d?.batteryAvailable ?? false; font.pixelSize: 14; text: "Battery"; color: Theme.ink }
                SegmentBar { x: 94; y: 72; width: 240; height: 18; count: 27; visible: card.d?.batteryAvailable ?? false; value: card.d?.battery ?? 0; color: Theme.ink; empty: Theme.mix(Theme.acid, Theme.ink, 0.22) }
                Label { x: 352; y: 72; visible: card.d?.batteryAvailable ?? false; font { bold: true; pixelSize: 14 } text: Math.round((card.d?.battery ?? 0) * 100) + "%"; color: Theme.ink }
            }
        }
        component Row_: Rectangle {
            id: line
            property var d
            property bool isNew: false
            property string failed: ""
            readonly property bool busy: d !== null && (d.pairing || d.state === BluetoothDeviceState.Connecting)
            // Say so if nothing came of it.
            onBusyChanged: if (busy) failed = ""; else if (d && !d.connected && !d.paired === isNew) failed = isNew ? "Did not pair" : "Could not connect"
            width: 512; height: 46; color: Theme.tile
            Glyph { x: 13; y: 12; width: 22; height: 22; name: line.d ? root.icon(line.d) : "bluetooth" }
            Label { x: 46; width: 170; anchors.verticalCenter: parent.verticalCenter; role: "display"; font.pixelSize: 15; text: line.d?.name ?? "" }
            Label { x: 222; width: 130; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 13; text: line.busy ? "Connecting" : line.failed; color: line.failed && !line.busy ? Theme.signal : Theme.quiet }
            Press { anchors { right: act.left; rightMargin: 6; verticalCenter: parent.verticalCenter } visible: !line.isNew; width: 34; height: 32; base: Theme.tile; icon: "close"; onPressed: line.sure ? line.d.forget() : line.ask() }
            property bool sure: false
            function ask() { sure = true; doubt.restart(); failed = "Click again to forget"; }
            Timer { id: doubt; interval: 3000; onTriggered: { line.sure = false; line.failed = ""; } }
            Press { id: act; anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } width: 92; height: 32; size: 13; base: line.isNew ? Theme.bone : Theme.line
                text: line.busy ? "Cancel" : line.isNew ? "Pair" : "Connect"
                onPressed: line.busy ? (line.d.pairing ? line.d.cancelPair() : line.d.disconnect()) : line.isNew ? line.d.pair() : line.d.connect() }
        }
        component Rows: Flickable {
            property var devices
            property bool isNew: false
            width: 512; height: Math.min(4, devices.length) * 50; contentHeight: devices.length * 50; clip: true; interactive: contentHeight > height; boundsBehavior: Flickable.StopAtBounds
            Repeater { model: parent.parent.devices.length; Row_ { required property int index; y: index * 50; d: parent.parent.devices[index] ?? null; isNew: parent.parent.isNew } }
        }
        Label { topPadding: 6; visible: root.known.length > 0; role: "display"; font.pixelSize: 17; text: "My devices" }
        Rows { visible: root.known.length > 0; devices: root.known }
        Rectangle { width: 512; height: 1; color: Theme.line }
        Item {
            width: 512; height: 38
            Label { anchors.verticalCenter: parent.verticalCenter; role: "display"; font.pixelSize: 17; text: "New devices" }
            Row {
                x: 170; anchors.verticalCenter: parent.verticalCenter; spacing: 4; visible: root.adapter?.discovering ?? false
                property int at: 0
                Timer { interval: 110; repeat: true; running: parent.visible; onTriggered: parent.at = (parent.at + 1) % 24 }
                Repeater { model: 20; Rectangle { required property int index; readonly property int behind: parent.at - index; width: 6; height: 16; color: behind >= 0 && behind < 4 ? Theme.acid : Theme.tile } }
            }
            Press { anchors { right: parent.right; rightMargin: 8 } width: 92; text: root.adapter?.discovering ? "Stop" : "Look"
                onPressed: { const start = !root.adapter.discovering; root.adapter.discovering = start; if (start) looking.restart(); else looking.stop(); } }
        }
        Rows { visible: root.fresh.length > 0; devices: root.fresh; isNew: true }
        Press { x: -14; base: Theme.ink; size: 13; text: "A device that needs a PIN? Open Bluetooth manager"; onPressed: { Quickshell.execDetached(["blueman-manager"]); S.Popouts.close(); } }
    }
}
