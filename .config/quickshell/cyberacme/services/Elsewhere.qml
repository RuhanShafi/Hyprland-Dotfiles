pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The time in the clock's second place. Only looks it up while the clock shows it, or the settings do.
Singleton {
    id: root
    readonly property bool wanted: Widgets.get("clock", "look") === "places" || Widgets.isEdited("clock") || Settings.open
    readonly property string place: Widgets.get("clock", "place").trim()
    property string found: ""          // the zone, or "" if there is no such place
    property int minutes: 0            // ahead of UTC
    property bool asked: false
    readonly property bool lost: asked && found === ""
    readonly property string time: {
        if (found === "") return "-";
        const d = Widgets.now;
        return Widgets.time(new Date(d.getTime() + (minutes + d.getTimezoneOffset()) * 60000));
    }
    onPlaceChanged: again.restart()
    onWantedChanged: again.restart()
    // Summer time comes and goes, so it asks every hour.
    readonly property int hour: Widgets.now.getHours()
    onHourChanged: again.restart()
    Component.onCompleted: again.restart()
    Timer { id: again; interval: 50; onTriggered: if (root.wanted) { look.running = false; look.command = ["sh", look.script, root.place]; look.running = true; } }
    Process {
        id: look
        readonly property string script: Quickshell.shellPath("scripts/zone.sh")
        stdout: StdioCollector {
            onStreamFinished: {
                const m = text.trim().match(/^(\S+) ([+-])(\d\d)(\d\d)$/);
                root.found = m ? m[1] : ""; root.asked = true;
                if (m) root.minutes = (m[2] === "-" ? -1 : 1) * (m[3] * 60 + +m[4]);
            }
        }
    }
}
