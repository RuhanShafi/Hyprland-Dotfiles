pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.config

// Where windows are opening and closing right now, as told by blocks.lua.
Singleton {
    id: root
    readonly property ListModel all: ListModel {}
    readonly property var screens: { const names = {}; for (let i = 0; i < all.count; i++) names[all.get(i).screen] = true; return names; }
    property int last: 0

    function add(opening, x, y, w, h, screen) {
        const monitor = Hyprland.monitors.values.find(m => m.name === screen);
        if (!monitor || !Config.motion.enabled || !Config.motion.windows || Overview.present || Switching.screen !== "") return;
        while (all.count > 5) all.remove(0);
        all.append({ key: ++last, opening: opening, px: x - monitor.x, py: y - monitor.y, pw: w, ph: h, screen: screen });
    }
    function done(key) { for (let i = 0; i < all.count; i++) if (all.get(i).key === key) return all.remove(i); }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            const m = event.name === "custom" ? event.data.match(/^cyberacme:window (open|close) (-?\d+) (-?\d+) (\d+) (\d+) (.+)$/) : null;
            if (m) root.add(m[1] === "open", Number(m[2]), Number(m[3]), Number(m[4]), Number(m[5]), m[6]);
        }
    }
}
