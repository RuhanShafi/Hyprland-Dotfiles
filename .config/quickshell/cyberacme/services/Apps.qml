pragma Singleton
import QtQuick
import Quickshell

// Which symbol stands for an app. The artwork is theme/graphics/app-*.svg.
Singleton {
    id: root
    // Matched against the window's class, first match wins.
    readonly property var known: [
        [/claude/i, "claude"], [/calinator|calendar/i, "calendar"], [/firefox|zen|chrom|brave|librewolf|vivaldi/i, "web"],
        [/code|codium|nvim|jetbrains|zed|sublime/i, "code"], [/kitty|alacritty|foot|ghostty|wezterm|konsole|terminal/i, "terminal"],
        [/dolphin|nautilus|thunar|nemo|pcmanfm/i, "files"], [/spotify|pwvucontrol|music/i, "music"],
        [/discord|vesktop|telegram|signal|slack|element/i, "chat"], [/steam|lutris|heroic|gamescope|minecraft/i, "game"],
        [/^mpv$|vlc|obs/i, "video"], [/spectacle|flameshot|screenshot|satty/i, "picture"], [/rustdesk|remmina|anydesk|moonlight|virt-manager/i, "remote"]
    ]
    // Everything else goes by the categories in its desktop file.
    readonly property var categories: [
        ["TerminalEmulator", "terminal"], ["WebBrowser", "web"], ["FileManager", "files"], ["Game", "game"],
        ["InstantMessaging", "chat"], ["Chat", "chat"], ["Email", "chat"], ["Settings", "settings"], ["Calendar", "calendar"], ["Development", "code"],
        ["Graphics", "picture"], ["Office", "document"], ["TextEditor", "document"], ["Audio", "music"], ["AudioVideo", "video"], ["Video", "video"], ["System", "settings"]
    ]

    function symbol(app) {
        DesktopEntries.applications.values.length; // look again once the desktop files have loaded
        const match = known.find(k => k[0].test(app));
        if (match) return "app-" + match[1];
        const has = DesktopEntries.heuristicLookup(app)?.categories ?? [];
        const kind = categories.find(c => has.includes(c[0]));
        return kind ? "app-" + kind[1] : "";
    }
    function title(app) { DesktopEntries.applications.values.length; return (DesktopEntries.heuristicLookup(app)?.name || app || "Window").replace(/ \(Launcher\)$/, ""); }
    // The short name people use.
    function brief(name) { return ({ "Visual Studio Code": "VS Code", "kitty": "Terminal" })[name] ?? name; }
    // The app's own icon, for apps without a symbol.
    function icon(app) {
        DesktopEntries.applications.values.length;
        return Quickshell.iconPath(DesktopEntries.heuristicLookup(app)?.icon || app.toLowerCase(), true);
    }
}
