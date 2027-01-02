pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.config

// Decides which popout is open: one at a time, on one screen.
Singleton {
    id: root
    property string current: ""
    property string screen: ""
    // The one on its way out, for as long as it takes to break up.
    property string leaving: ""
    property string leavingScreen: ""
    property bool keys: false          // being used from the keyboard, so show where you are
    property real at: 0                // middle of the item that opened it, along its bar

    // The panels in modules/popouts, and which bar they hang from. The tray has its own window.
    readonly property var panels: ({
        system:    { file: "System.qml",    width: 740, bar: "top" },
        network:   { file: "Network.qml",   width: 600, bar: "top" },
        weather:   { file: "Weather.qml",   width: 700, bar: "top" },
        calendar:  { file: "Calendar.qml",  width: Agenda.present ? 1056 : 636, bar: "top" },
        music:     { file: "Music.qml",     width: 640, bar: "top" },
        volume:    { file: "Volume.qml",    width: 640, bar: "rail" },
        servers:   { file: "Servers.qml",   width: 1060, bar: "rail" },
        battery:   { file: "Battery.qml",   width: 640, bar: "rail" },
        bluetooth: { file: "Bluetooth.qml", width: 560, bar: "rail" },
        notifications: { file: "Notifications.qml", width: 600, bar: "rail" }
    })
    readonly property var built: ["tray", ...Object.keys(panels)]

    function isOpen(name, onScreen) { return current === name && screen === onScreen; }
    function toggle(name, onScreen, position) {
        if (isOpen(name, onScreen)) return close();
        close();
        if (built.includes(name)) { screen = onScreen; at = position; current = name; }
    }
    function close() {
        if (current === "") return;
        keys = false;
        leaving = current; leavingScreen = screen; current = ""; left.restart();
    }
    function isPresent(name, onScreen) { return isOpen(name, onScreen) || (leaving === name && leavingScreen === onScreen); }
    Timer { id: left; interval: 260 * Math.max(1, Config.motion.speed); onTriggered: root.leaving = "" }

    // Bar items sign in here, so that a popout opened by a key still lines up with its item.
    property var items: []
    property bool ready: false         // the bars are up, and with them a place for every panel
    function focused() { return Hyprland.focusedMonitor?.name ?? ""; }
    function openFrom(name) {
        const here = focused();
        const item = items.find(i => i.popout === name && i.available && i.bar.screen.name === here);
        // Without its item it hangs from the edge all the same, near where that would be.
        const empty = (name === "music" && !Media.present) || (name === "battery" && !Power.present);
        if (!item && (!ready || empty || !(name in panels))) return false;
        toggle(name, here, item ? item.middle() : 100000);
        return true;
    }
}
