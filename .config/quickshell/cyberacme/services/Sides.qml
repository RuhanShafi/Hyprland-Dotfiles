pragma Singleton
import QtQuick
import Quickshell
import qs.config

// Which edge each bar is on, for every screen. Everything that sits beside a bar asks here.
// Config.bar.places holds what you changed: { "eDP-1": { top: "bottom", rail: "off" } }.
// The bars keep their names, "top" and "rail", wherever they are.
Singleton {
    id: root
    readonly property var choices: ({ top: ["top", "bottom", "off"], rail: ["left", "right", "off"] })
    // Two profiles, which follow what is plugged in: "alone" with one screen, "docked" with more.
    // Config.bar.docked holds only what is different from being alone.
    readonly property string profile: Quickshell.screens.length > 1 ? "docked" : "alone"
    function at(which, screen, bar) { if (Config.bar.off.includes(bar)) return "off"; const mine = (which === "docked" ? Config.bar.docked : Config.bar.places)[screen]?.[bar]; return choices[bar].includes(mine) ? mine : initial(which, screen, bar); }
    // Where it is without a choice of its own: docked starts out the same as alone.
    function initial(which, screen, bar) { return which === "docked" ? at("alone", screen, bar) : choices[bar][0]; }
    function of(screen, bar) { return at(profile, screen, bar); }
    function on(screen, bar) { return of(screen, bar) !== "off"; }
    function size(screen, bar, which) { return at(which ?? profile, screen, bar) === "off" ? 0 : deep(screen, bar); }
    // A screen with bars of its own can have its own sizes too.
    function deep(screen, bar) { return Bars.of(screen, bar + "Size"); }
    // How much of each edge the bars take.
    function left(screen) { return of(screen, "rail") === "left" ? deep(screen, "rail") : 0; }
    function right(screen) { return of(screen, "rail") === "right" ? deep(screen, "rail") : 0; }
    function top(screen) { return of(screen, "top") === "top" ? deep(screen, "top") : 0; }
    function bottom(screen) { return of(screen, "top") === "bottom" ? deep(screen, "top") : 0; }

    // Where the vertical bar really drew its menu and bell, for each screen: { menu: { y, height }, ... }.
    // The lock screen asks for it, so that its own sit in the same place.
    property var spots: ({})
    function note(screen, where) { if (JSON.stringify(spots[screen]) !== JSON.stringify(where)) spots = Object.assign({}, spots, { [screen]: where }); }

    // For the profile in use, unless another is given.
    function put(screen, bar, where, which) {
        const into = which ?? profile;
        if (!screen || !["alone", "docked"].includes(into) || !(choices[bar] ?? []).includes(where)) return false;
        // A bar that is off everywhere comes back with a place on any screen.
        const back = where !== "off" && Config.bar.off.includes(bar) ? [["bar.off", Config.bar.off.filter(b => b !== bar)]] : [];
        const path = into === "docked" ? "bar.docked" : "bar.places";
        const all = JSON.parse(JSON.stringify(Config.value(path))), mine = all[screen] ?? {};
        if (where === (into === "docked" ? (Config.bar.places[screen]?.[bar] ?? choices[bar][0]) : choices[bar][0])) delete mine[bar]; else mine[bar] = where;
        if (Object.keys(mine).length > 0) all[screen] = mine; else delete all[screen];
        return Config.setAll([[path, all], ...back]);
    }
    function title(screen) { return screen.startsWith("eDP") ? "Laptop" : screen; }
    function told(places, none) { const names = Object.keys(places); return names.length === 0 ? none : names.map(title).join(", "); }
}
