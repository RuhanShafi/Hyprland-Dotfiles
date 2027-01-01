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
    function at(which, screen, bar) { const mine = (which === "docked" ? Config.bar.docked : Config.bar.places)[screen]?.[bar]; return choices[bar].includes(mine) ? mine : initial(which, screen, bar); }
    // Where it is without a choice of its own: docked starts out the same as alone.
    function initial(which, screen, bar) { return which === "docked" ? at("alone", screen, bar) : choices[bar][0]; }
    function of(screen, bar) { return at(profile, screen, bar); }
    function on(screen, bar) { return of(screen, bar) !== "off"; }
    function size(screen, bar, which) { return at(which ?? profile, screen, bar) === "off" ? 0 : bar === "top" ? Config.bar.topSize : Config.bar.railSize; }
    // How much of each edge the bars take.
    function left(screen) { return of(screen, "rail") === "left" ? Config.bar.railSize : 0; }
    function right(screen) { return of(screen, "rail") === "right" ? Config.bar.railSize : 0; }
    function top(screen) { return of(screen, "top") === "top" ? Config.bar.topSize : 0; }
    function bottom(screen) { return of(screen, "top") === "bottom" ? Config.bar.topSize : 0; }

    // Where the vertical bar really drew its menu and bell, for each screen: { menu: { y, height }, ... }.
    // The lock screen asks for it, so that its own sit in the same place.
    property var spots: ({})
    function note(screen, where) { if (JSON.stringify(spots[screen]) !== JSON.stringify(where)) spots = Object.assign({}, spots, { [screen]: where }); }

    // For the profile in use, unless another is given.
    function put(screen, bar, where, which) {
        const into = which ?? profile;
        if (!screen || !["alone", "docked"].includes(into) || !(choices[bar] ?? []).includes(where)) return false;
        const path = into === "docked" ? "bar.docked" : "bar.places";
        const all = JSON.parse(JSON.stringify(Config.value(path))), mine = all[screen] ?? {};
        if (where === initial(into, screen, bar)) delete mine[bar]; else mine[bar] = where;
        if (Object.keys(mine).length > 0) all[screen] = mine; else delete all[screen];
        return Config.set(path, all);
    }
    function title(screen) { return screen.startsWith("eDP") ? "Laptop" : screen; }
    function told(places, none) { const names = Object.keys(places); return names.length === 0 ? none : names.map(title).join(", "); }
}
