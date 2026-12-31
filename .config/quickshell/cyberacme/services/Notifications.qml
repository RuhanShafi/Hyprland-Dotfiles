pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// swaync owns notifications for now. Only this file changes when the shell takes over (step 6d).
Singleton {
    id: root
    property int count: 0
    property bool silenced: false
    property bool ready: false

    function toggleList() { Quickshell.execDetached(["swaync-client", "-t", "-sw"]); }
    function toggleSilence() { Quickshell.execDetached(["swaync-client", "-d", "-sw"]); }

    Process {
        id: feed
        running: true
        command: ["swaync-client", "-swb"]
        stdout: SplitParser {
            onRead: line => {
                try {
                    const data = JSON.parse(line);
                    root.count = parseInt(data.text) || 0;
                    root.silenced = data.alt.startsWith("dnd");
                    root.ready = true;
                } catch (error) {}
            }
        }
        onExited: { root.ready = false; again.start(); }
    }
    Timer { id: again; interval: 3000; onTriggered: feed.running = true }
}
