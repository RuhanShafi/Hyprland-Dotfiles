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
    property string side: "top"        // the bar it hangs from
    property string traySide: "rail"   // and the one the tray does
    property string subject: ""        // which group is open
    property real at: 0                // middle of the item that opened it, along its bar

    property real wide: 0              // how wide the open one is

    // The panels in modules/popouts, and which bar they hang from without a widget of theirs. The tray has its own window.
    readonly property var panels: ({
        system:    { file: "System.qml",    width: 740, bar: "top" },
        network:   { file: "Network.qml",   width: 600, bar: "top" },
        weather:   { file: "Weather.qml",   width: 700, bar: "top" },
        calendar:  { file: "Calendar.qml",  width: 636, bar: "top" },
        music:     { file: "Music.qml",     width: 640, bar: "top" },
        volume:    { file: "Volume.qml",    width: 640, bar: "rail" },
        servers:   { file: "Servers.qml",   width: 1060, bar: "rail" },
        battery:   { file: "Battery.qml",   width: 640, bar: "rail" },
        bluetooth: { file: "Bluetooth.qml", width: 560, bar: "rail" },
        notifications: { file: "Notifications.qml", width: 600, bar: "rail" },
        group:     { file: "Folded.qml",    width: 200, bar: "" },      // what is in a folded group
        edit:      { file: "Edit.qml",      width: 590, bar: "" }       // services/Widgets.qml opens it, on the bar with the widget
    })
    readonly property var built: ["tray", ...Object.keys(panels)]

    function isOpen(name, onScreen) { return current === name && screen === onScreen; }
    function toggle(name, onScreen, position, from) {
        if (isOpen(name, onScreen)) return close();
        close();
        if (name === "tray") traySide = from ?? "rail";
        if (built.includes(name)) { screen = onScreen; side = from ?? (panels[name]?.bar || "rail"); at = position; current = name; }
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
        // A group by its name, such as group:1.
        if (name.startsWith("group")) { const g = Widgets.items.find(i => i.moduleId === name && i.bar.screen.name === here && i.there && i.interactive); if (g) Widgets.openGroup(g); return g !== undefined; }
        const item = items.find(i => i.popout === name && i.there && i.bar.screen.name === here);
        // Without its item it hangs from the edge all the same, near where that would be.
        const empty = name === "edit" || (name === "music" && !Media.present) || (name === "battery" && !Power.present);
        if (!item && (!ready || empty || !(name in panels))) return false;
        toggle(name, here, item ? item.middle() : 100000, item?.bar.side);
        return true;
    }
}
