pragma Singleton
import QtQuick

// Ready-made colours, for when neither the wallpaper nor matugen decides. Add one here and it is in the settings.
// `colours` has every role in Theme.qml. `swatches` are offered when you change one, `terminal` are Kitty's sixteen.
QtObject {
    id: root
    readonly property var roles: ["accent", "music", "quiet", "tile", "panel", "line", "acid", "bone", "steel", "dim", "ink", "signal"]
    readonly property var list: [
        {
            id: "default", name: "Default", note: "CyberAcme",
            colours: { accent: "#FFB2BE", music: "#FFB595", quiet: "#8B959A", tile: "#24282C", panel: "#17191C", line: "#2A2E32", acid: "#C8FF00", bone: "#E6E8E3", steel: "#8B959A", dim: "#3A4146", ink: "#0B0C0E", signal: "#FF4B1F" },
            swatches: ["#FFB2BE", "#FFB595", "#F5D27E", "#C8FF00", "#7FC4B8", "#9ACBFA", "#B3A7FF", "#C99AC0", "#FF4B1F", "#E6E8E3", "#8B959A", "#3A4146", "#17191C", "#0B0C0E"]
        },
        catppuccin("mocha", "Mocha", "Catppuccin, darkest", ["#f5e0dc", "#f2cdcd", "#f5c2e7", "#cba6f7", "#f38ba8", "#eba0ac", "#fab387", "#f9e2af", "#a6e3a1", "#94e2d5", "#89dceb", "#74c7ec", "#89b4fa", "#b4befe"],
            { text: "#cdd6f4", sub1: "#bac2de", sub0: "#a6adc8", over2: "#9399b2", over0: "#6c7086", surf2: "#585b70", surf1: "#45475a", surf0: "#313244", base: "#1e1e2e", crust: "#11111b" }),
        catppuccin("macchiato", "Macchiato", "Catppuccin, medium", ["#f4dbd6", "#f0c6c6", "#f5bde6", "#c6a0f6", "#ed8796", "#ee99a0", "#f5a97f", "#eed49f", "#a6da95", "#8bd5ca", "#91d7e3", "#7dc4e4", "#8aadf4", "#b7bdf8"],
            { text: "#cad3f5", sub1: "#b8c0e0", sub0: "#a5adcb", over2: "#939ab7", over0: "#6e738d", surf2: "#5b6078", surf1: "#494d64", surf0: "#363a4f", base: "#24273a", crust: "#181926" }),
        catppuccin("frappe", "Frapp\u00e9", "Catppuccin, softest", ["#f2d5cf", "#eebebe", "#f4b8e4", "#ca9ee6", "#e78284", "#ea999c", "#ef9f76", "#e5c890", "#a6d189", "#81c8be", "#99d1db", "#85c1dc", "#8caaee", "#babbf1"],
            { text: "#c6d0f5", sub1: "#b5bfe2", sub0: "#a5adce", over2: "#949cbb", over0: "#737994", surf2: "#626880", surf1: "#51576d", surf0: "#414559", base: "#303446", crust: "#232634" })
    ]
    // Catppuccin's fourteen colours in its own order, rosewater to lavender, and its greys.
    function catppuccin(id, name, note, c, g) {
        return {
            id: "catppuccin-" + id, name: name, note: note, swatches: c,
            colours: { accent: c[3], music: c[6], quiet: g.sub0, tile: g.surf0, panel: g.base, line: g.surf1, acid: c[8], bone: g.text, steel: g.over2, dim: g.surf1, ink: g.crust, signal: c[4] },
            terminal: [g.surf1, c[4], c[8], c[7], c[12], c[2], c[9], g.sub1, g.surf2, c[4], c[8], c[7], c[12], c[2], c[9], g.sub0]
        };
    }
    function find(id) { return list.find(s => s.id === id) ?? list[0]; }
    function valid(c) { return typeof c === "string" && /^#[0-9a-f]{6}$/i.test(c); }
}
