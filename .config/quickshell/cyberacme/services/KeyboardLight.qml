pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The keyboard light, 0 to 3. The laptop changes it by itself when you press its keys, and
// UPower announces the new level.
Singleton {
    id: root
    readonly property string folder: "/sys/class/leds/asus::kbd_backlight/"
    property int level: 0
    property int max: 0
    readonly property bool present: max > 0
    signal adjusted()

    FileView { path: root.folder + "max_brightness"; blockLoading: true; printErrors: false; onLoaded: root.max = parseInt(text()) || 0 }
    FileView { id: value; path: root.folder + "brightness"; blockAllReads: true; printErrors: false }

    function read() { value.reload(); level = parseInt(value.text()) || 0; }
    function step(by) {
        if (!present) return false;
        read();
        level = Math.max(0, Math.min(max, level + by));
        Quickshell.execDetached(["brightnessctl", "-q", "-d", "asus::kbd_backlight", "set", String(level)]);
        adjusted();
        return true;
    }
    onPresentChanged: if (present) read()

    Process {
        id: listen
        running: root.present
        command: ["sh", "-c", "path=$(busctl tree org.freedesktop.UPower --list | grep KbdBacklight/ | head -n 1); [ -n \"$path\" ] && exec gdbus monitor --system --dest org.freedesktop.UPower --object-path \"$path\""]
        stdout: SplitParser {
            // "internal" is the keyboard itself. Anything else was set by a program.
            onRead: line => {
                const found = line.match(/BrightnessChangedWithSource \((\d+), 'internal'\)/);
                if (found) { root.level = parseInt(found[1]); root.adjusted(); }
            }
        }
    }
}
