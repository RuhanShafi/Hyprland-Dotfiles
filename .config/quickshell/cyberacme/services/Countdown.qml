pragma Singleton
import QtQuick
import Quickshell

// A timer, started from the calendar and shown on the clock.
Singleton {
    id: root
    property int minutes: 0
    property double ends: 0
    property int left: 0               // seconds
    readonly property bool running: ends > 0
    readonly property string text: Media.time(left)

    function start(length) { minutes = length; ends = Date.now() + length * 60000; tick(); }
    function stop() { ends = 0; left = 0; minutes = 0; }
    function tick() {
        left = Math.max(0, Math.ceil((ends - Date.now()) / 1000));
        if (left > 0) return;
        const length = minutes; stop();
        Quickshell.execDetached(["notify-send", "-a", "Timer", "Time is up", length === 60 ? "Your 1 hour timer has finished" : "Your " + length + " minute timer has finished"]);
    }
    Timer { interval: 1000; repeat: true; running: root.running; onTriggered: root.tick() }
}
