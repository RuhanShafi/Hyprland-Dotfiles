pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Caps Lock, read from the keyboard lights. Their numbers change, so they are looked up.
Singleton {
    id: root
    property bool on: false
    property var lights: []

    Process {
        id: find
        running: true
        command: ["sh", "-c", "ls -d /sys/class/leds/*::capslock/brightness 2>/dev/null"]
        stdout: StdioCollector { onStreamFinished: root.lights = text.trim().split("\n").filter(path => path) }
    }
    Variants {
        id: files
        model: root.lights
        FileView {
            required property string modelData
            path: modelData; blockLoading: true; printErrors: false
            onLoadFailed: find.running = true
        }
    }
    Timer {
        interval: 1000; repeat: true; running: root.lights.length > 0; triggeredOnStart: true
        onTriggered: {
            let lit = false;
            for (const file of files.instances) { file.reload(); lit = lit || parseInt(file.text()) > 0; }
            root.on = lit;
        }
    }
}
