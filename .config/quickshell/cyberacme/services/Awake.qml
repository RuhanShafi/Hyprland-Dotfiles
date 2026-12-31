pragma Singleton
import QtQuick
import Quickshell

// Keeps the screen on. The rail holds the inhibitor, because it needs a window.
Singleton {
    property bool on: false
    function toggle() { on = !on; }
}
