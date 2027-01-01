pragma Singleton
import QtQuick
import Quickshell

// Closes a window that is being shown live somewhere. Asking Hyprland for a picture of a window that has just gone ends
// the shell's connection, and the shell with it. So whatever shows it stops first, and then it is asked to close.
Singleton {
    id: root
    property var list: []              // addresses. Show nothing live of these.
    property var views: []             // the same ones, as what is captured
    property var waiting: []
    function close(window) {
        if (!window?.wayland || list.includes(window.address)) return;
        list = [...list, window.address]; views = [...views, window.wayland]; waiting = [...waiting, window]; soon.restart(); over.restart();
    }
    Timer { id: soon; interval: 120; onTriggered: { const all = root.waiting; root.waiting = []; all.forEach(w => w?.wayland?.close()); } }
    // It may have asked whether to save, and stayed.
    Timer { id: over; interval: 2500; onTriggered: { root.list = []; root.views = []; } }
}
