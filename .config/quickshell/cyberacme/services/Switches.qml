pragma Singleton
import QtQuick
import Quickshell

// The quick switches, in one list. Only the shell uses this: the lock screen asks it over IPC (`switches`), since
// these services belong to the shell.
Singleton {
    id: root
    readonly property var list: [
        { name: "silence", title: "Silence", icon: Notifications.silenced ? "bell-off" : "bell", on: Notifications.silenced, says: Notifications.silenced ? "On" : "Off" },
        { name: "awake", title: "Keep awake", icon: "awake", on: Awake.on, says: Awake.on ? "On" : "Off" },
        { name: "night", title: "Night light", icon: "night-light", on: NightLight.on, says: NightLight.on ? "On" : "Off" }
    ].concat(PowerMode.current < 0 ? [] : [{ name: "power", title: "Power", icon: "power-mode", on: PowerMode.current !== 1, says: PowerMode.names[PowerMode.current] }])
    function flip(name) {
        if (name === "silence") Notifications.toggleSilence();
        else if (name === "awake") Awake.toggle();
        else if (name === "night") NightLight.toggle();
        else if (name === "power") PowerMode.next();
    }
}
