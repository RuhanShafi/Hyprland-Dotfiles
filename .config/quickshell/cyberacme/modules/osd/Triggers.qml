import QtQuick
import Quickshell
import qs.config
import qs.services

// Turns changes into displays. The first value of everything is only remembered, so logging in is quiet.
Scope {
    id: root
    property bool settled: false
    property var last: ({})
    Timer { interval: 4000; running: true; onTriggered: root.settled = true }

    // Remembers a value. True when it differs from a value already known.
    function changed(name, value) {
        const known = name in last, before = last[name];
        last[name] = value;
        return settled && known && before !== value;
    }

    // Volume. A new output brings its own volume, which is not something you changed.
    property double switched: 0
    function volume() {
        if (!Audio.ready) return;
        const output = changed("sink", Audio.sink.id), level = changed("volume", Audio.percent + (Audio.muted ? "m" : ""));
        if (output) switched = Date.now();
        // Headphones already announce themselves.
        if (output && !(Osd.open && Osd.kind === "device")) Osd.show("output");
        else if (level && Date.now() - switched > 1000) Osd.show("volume");
    }
    Connections {
        target: Audio
        function onPercentChanged() { Qt.callLater(root.volume); }
        function onMutedChanged() { Qt.callLater(root.volume); }
        function onReadyChanged() { Qt.callLater(root.volume); }
        function onSinkChanged() { Qt.callLater(root.volume); }
    }
    // Only muting: some apps adjust the microphone level all the time.
    function microphone() {
        if (!Microphone.ready) return;
        const other = changed("source", Microphone.source.id);
        if (changed("microphone", Microphone.muted) && !other) Osd.show("microphone");
    }
    Connections {
        target: Microphone
        function onMutedChanged() { Qt.callLater(root.microphone); }
        function onReadyChanged() { Qt.callLater(root.microphone); }
        function onSourceChanged() { Qt.callLater(root.microphone); }
    }

    Connections { target: Brightness; function onAdjusted() { Osd.show("brightness"); } }
    Connections { target: KeyboardLight; function onAdjusted() { Osd.show("keyboard"); } }

    // Switches
    Connections { target: Awake; function onOnChanged() { Osd.show("awake"); } }
    Connections { target: Caps; function onOnChanged() { if (root.settled) Osd.show("caps"); } }
    readonly property var silenced: Notifications.ready ? Notifications.silenced : null
    onSilencedChanged: if (silenced !== null && changed("silenced", silenced)) Osd.show("silenced")
    readonly property var night: NightLight.ready ? NightLight.on : null
    onNightChanged: if (night !== null && changed("night", night)) Osd.show("night")
    readonly property int power: PowerMode.current
    onPowerChanged: if (power >= 0 && changed("power", power)) Osd.show("power")

    // Battery
    readonly property var plugged: Power.present ? Power.plugged : null
    onPluggedChanged: {
        if (plugged === null) return;
        if (plugged) Osd.clearLow();
        if (changed("plugged", plugged)) Osd.show("charger");
        level();
    }
    property int warned: 101           // lowest limit already announced since unplugging
    function level() {
        if (!Power.present) return;
        if (Power.plugged) { warned = 101; return; }
        const limit = Power.percent <= Config.battery.critical ? Config.battery.critical : Power.percent <= Config.battery.warn ? Config.battery.warn : 101;
        if (limit >= warned) return;
        // At login, only a critical battery is worth saying.
        if (!settled && limit !== Config.battery.critical) { warned = limit; return; }
        warned = limit;
        Osd.show(limit === Config.battery.critical ? "low" : "battery");
    }
    Connections { target: Power; function onPercentChanged() { root.level(); } }

    // Bluetooth
    property var devices: null
    readonly property var connected: BluetoothInfo.connected
    onConnectedChanged: {
        const before = devices;
        devices = connected.map(d => ({ id: d.address, name: d.name, icon: d.icon }));
        if (!settled || before === null) return;
        const came = connected.find(d => !before.some(b => b.id === d.address)), gone = before.find(b => !devices.some(d => d.id === b.id));
        if (came) news.device = came, news.restart();
        else if (gone) Osd.show("device", { name: gone.name, icon: gone.icon, on: false });
    }
    // The battery level arrives a moment after the connection.
    Timer {
        id: news
        property var device
        interval: 900
        onTriggered: if (device?.connected) Osd.show("device", { name: device.name, icon: device.icon, on: true, level: device.batteryAvailable ? device.battery : -1 })
    }

    // Network, once it has held for a while, so brief drops stay quiet.
    readonly property string network: Network.online ? "on:" + Network.name : "off"
    onNetworkChanged: steady.restart()
    property string lastName: ""
    Timer {
        id: steady
        interval: 2500; running: true
        onTriggered: {
            const was = root.lastName;
            if (Network.online) root.lastName = Network.name;
            if (root.changed("network", root.network)) Osd.show("network", { name: Network.online ? Network.name : was, on: Network.online });
        }
    }
}
