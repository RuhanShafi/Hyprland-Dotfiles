pragma Singleton
import QtQuick
import Quickshell

// Everything that can go on a bar. The bars are built from Config.bar.top and Config.bar.rail,
// which hold these names in order. Set `file` once an item has been built.
Singleton {
    id: root

    readonly property var items: ({
        menu:          { title: "Menu",          bars: ["rail"],        popout: "",              file: "items/Menu.qml" },
        workspaces:    { title: "Workspaces",    bars: ["rail"],        popout: "",              file: "items/Workspaces.qml" },
        wallpaper:     { title: "Wallpaper",     bars: ["top", "rail"], popout: "",              file: "items/Wallpaper.qml" },
        status:        { title: "Awake, caps",   bars: ["rail"],        popout: "",              file: "items/Status.qml" },
        tray:          { title: "Hidden apps",   bars: ["rail"],        popout: "tray",          file: "items/Tray.qml" },
        bluetooth:     { title: "Bluetooth",     bars: ["rail"],        popout: "bluetooth",     file: "items/Bluetooth.qml" },
        servers:       { title: "Servers",       bars: ["rail"],        popout: "servers",       file: "items/Servers.qml" },
        volume:        { title: "Volume",        bars: ["rail"],        popout: "volume",        file: "items/Volume.qml" },
        battery:       { title: "Battery",       bars: ["rail"],        popout: "battery",       file: "items/Battery.qml" },
        notifications: { title: "Notifications", bars: ["rail"],        popout: "notifications", file: "items/Notifications.qml" },
        music:         { title: "Music",         bars: ["top"],         popout: "music",         file: "items/Music.qml" },
        cpu:           { title: "Processor",     bars: ["top"],         popout: "system",        file: "items/Cpu.qml" },
        memory:        { title: "Memory",        bars: ["top"],         popout: "system",        file: "items/Memory.qml" },
        temperature:   { title: "Temperature",   bars: ["top"],         popout: "system",        file: "items/Temperature.qml" },
        network:       { title: "Network",       bars: ["top"],         popout: "network",       file: "items/Network.qml" },
        weather:       { title: "Weather",       bars: ["top"],         popout: "weather",       file: "items/Weather.qml" },
        clock:         { title: "Clock",         bars: ["top"],         popout: "calendar",      file: "items/Clock.qml" }
    })

    // The names in `list` that can be shown on `bar`. Unknown or misplaced ones are skipped.
    function usable(list, bar) {
        return list.filter(name => name in items && items[name].bars.includes(bar));
    }
}
