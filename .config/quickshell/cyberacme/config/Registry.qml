pragma Singleton
import QtQuick
import Quickshell

// Everything that can go on a bar. The bars are built from Config.bar.top and Config.bar.rail,
// which hold these names in order. Any of them can be on either.
// native: the bar its own drawing is made for. On the other one it is put together by Looks.qml. "" draws both itself.
Singleton {
    id: root

    readonly property var items: ({
        menu:          { title: "Menu",          native: "",     popout: "",              file: "items/Menu.qml" },
        workspaces:    { title: "Workspaces",    native: "",     popout: "",              file: "items/Workspaces.qml" },
        wallpaper:     { title: "Wallpaper",     native: "",     popout: "",              file: "items/Wallpaper.qml" },
        status:        { title: "Awake, caps",   native: "",     popout: "",              file: "items/Status.qml" },
        drawer:        { title: "Drawer",        native: "",     popout: "drawer",        file: "items/Cluster.qml" }, // holds any of the others
        tray:          { title: "System tray",   native: "",     popout: "tray",          file: "items/Tray.qml" },
        bluetooth:     { title: "Bluetooth",     native: "rail", popout: "bluetooth",     file: "items/Bluetooth.qml" },
        servers:       { title: "Servers",       native: "rail", popout: "servers",       file: "items/Servers.qml" },
        volume:        { title: "Volume",        native: "rail", popout: "volume",        file: "items/Volume.qml" },
        battery:       { title: "Battery",       native: "rail", popout: "battery",       file: "items/Battery.qml" },
        notifications: { title: "Notifications", native: "",     popout: "notifications", file: "items/Notifications.qml" },
        music:         { title: "Music",         native: "top",  popout: "music",         file: "items/Music.qml" },
        cpu:           { title: "Processor",     native: "top",  popout: "system",        file: "items/Cpu.qml" },
        memory:        { title: "Memory",        native: "top",  popout: "system",        file: "items/Memory.qml" },
        temperature:   { title: "Temperature",   native: "top",  popout: "system",        file: "items/Temperature.qml" },
        network:       { title: "Network",       native: "top",  popout: "network",       file: "items/Network.qml" },
        weather:       { title: "Weather",       native: "top",  popout: "weather",       file: "items/Weather.qml" },
        clock:         { title: "Clock",         native: "top",  popout: "calendar",      file: "items/Clock.qml" },
        // As many as you like: each has a number, such as "group:1". See services/Bars.qml.
        group:         { title: "Group",         native: "",     popout: "group",         file: "items/Cluster.qml", made: true },
        line:          { title: "Divider",       native: "",     popout: "",              file: "items/Divider.qml", made: true },
        gap:           { title: "Gap",           native: "",     popout: "",              file: "items/Space.qml", made: true },
        // The ones you made yourself, such as "own:1". See services/Own.qml.
        own:           { title: "Your own",      native: "",     popout: "",              file: "items/Own.qml", made: true }
    })

    function kind(name) { return name.split(":")[0]; }
    function about(name) { return items[kind(name)] ?? null; }
    // The names in `list` that exist, each once.
    function usable(list) {
        return [...new Set(list)].filter(name => typeof name === "string" && (about(name)?.file ?? "") !== "" && (about(name).made === true) === name.includes(":") && (kind(name) !== "own" || name in Config.own.widgets));
    }
}
