pragma Singleton
import QtQuick
import Quickshell

// Keeps the screen on. Reserve.qml holds the inhibitor, because it needs a window that is there even with the bars off.
Singleton {
    property bool on: false
    function toggle() { on = !on; }
}
