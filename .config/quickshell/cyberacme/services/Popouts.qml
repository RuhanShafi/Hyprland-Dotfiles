pragma Singleton
import QtQuick
import Quickshell

// Decides which popout is open: one at a time, on one screen.
Singleton {
    id: root
    property string current: ""
    property string screen: ""
    property real at: 0                // middle of the item that opened it

    readonly property var built: ["tray"]
    // What to run until a popout is built.
    readonly property var stand: ({
        bluetooth: ["blueman-manager"], volume: ["pwvucontrol"], battery: ["wlogout"], system: ["kitty", "btop"], network: ["nm-connection-editor"]
    })

    function isOpen(name, onScreen) { return current === name && screen === onScreen; }
    function toggle(name, onScreen, position) {
        if (isOpen(name, onScreen)) return close();
        if (built.includes(name)) { screen = onScreen; at = position; current = name; }
        else { close(); if (stand[name]) Quickshell.execDetached(stand[name]); }
    }
    function close() { current = ""; }
}
