import QtQuick
import Quickshell
import qs.theme
import qs.config
import qs.components
import qs.modules.settings
import qs.modules.widgets
import qs.modules.bar
import qs.services as S

// Both bars as they look now, and everything about the widget you click. One mouse area does all the dragging, so
// that moving a widget never takes away what is being held.
Item {
    id: root
    property string tab: "Widgets"
    property string menu: "calendar"   // the submenu on show
    // What is held, and what was last clicked: its name and the place it came from: a bar, a group,
    // "" for put away, or "new" for one to add.
    property string held: ""
    property string heldFrom: ""
    property real heldX: 0
    property real heldY: 0
    property string picked: "clock"
    property string pickedFrom: "top"
    // Where it would go: "top", "rail", a group or "", and at which place.
    property string over: ""
    property int at: 0
    function pick(name, from) { picked = name; pickedFrom = from; }
    Component.onCompleted: {
        S.Bars.screen = S.Settings.output?.name ?? "";
        const aim = S.Settings.aim; S.Settings.aim = "";
        const name = aim.startsWith("widgets.") ? aim.slice(8) : aim === "bar.spectrum" ? "wallpaper" : S.Bars.place("clock") !== "" ? "clock" : "workspaces";
        pick(name, S.Bars.place(name));
        if (aim.startsWith("menus.")) { menu = aim.slice(6); tab = "Submenus"; }
        if (["bar.topSize", "bar.railSize", "bar.places", "bar.docked", "bar.screens", "bar.off", "bar.hide", "bar.twice", "bar.full"].includes(aim)) tab = "Screens";
        if (aim === "presets.saved") tab = "Presets";
        if (aim === "own.widgets") tab = "Your own";
    }

    Row {
        spacing: 6
        Repeater { model: ["Widgets", "Submenus", "Presets", "Screens", "Your own"]; Press { required property string modelData; width: 190; height: 46; size: 15; text: modelData; selected: modelData === root.tab; onPressed: root.tab = modelData } }
    }
    Loader { y: 64; width: 1460; active: root.tab === "Presets"; sourceComponent: Presets { onEdit: root.tab = "Widgets" } }
    Loader { y: 64; width: 1460; active: root.tab === "Screens"; sourceComponent: Screens { onEdit: root.tab = "Widgets" } }
    Loader { y: 64; width: 1460; active: root.tab === "Your own"; sourceComponent: Yours {} }
    // Which bars these are, when a screen has its own.
    Row {
        visible: root.tab === "Widgets" && Object.keys(Config.bar.screens).length > 0; anchors.right: parent.right; spacing: 6
        Repeater { model: Quickshell.screens; Press { required property var modelData; height: 46; text: S.Sides.title(modelData.name); selected: modelData.name === S.Bars.screen; onPressed: S.Bars.screen = modelData.name } }
    }
    Loader { y: 62; width: 1460; height: 874; active: root.tab === "Submenus"; sourceComponent: Submenus { menu: root.menu; onMenuChanged: root.menu = menu } }

    Item {
        id: stage
        visible: root.tab === "Widgets"
        y: 62; width: 1460; height: 874
        // Like the real ones on this screen.
        readonly property var screen: Quickshell.screens.find(s => s.name === S.Bars.screen) ?? S.Settings.output ?? Quickshell.screens[0]
        readonly property bool low: S.Sides.of(screen?.name ?? "", "top") === "bottom"
        readonly property bool mirror: S.Sides.of(screen?.name ?? "", "rail") === "right"
        readonly property real barY: low ? height - 31 : 1
        readonly property real barX: mirror ? width - 49 : 1

        // How long each is, which they say once they are drawn.
        property var longs: ({})
        function say(id, long) { if (longs[id] !== long) longs = Object.assign({}, longs, { [id]: long }); }
        function size(bar, name) { return longs[bar + " " + name] ?? 60; }
        // Where each goes, as { id: [from, length] }. "" is the gap for the one that is held.
        function lay(bar, still) {
            const list = S.Bars.list(bar).filter(n => !(n === root.held && root.heldFrom === bar)), room = bar === "top" ? width - 52 : height - 2;
            if (!still && root.held !== "" && root.over === bar) list.splice(root.at, 0, "");
            const one = n => n === "" ? 62 : S.Bars.fills(n) ? 0 : size(bar, n), used = list.reduce((a, n) => a + one(n), 0), fills = list.filter(n => n !== "" && S.Bars.fills(n)).length;
            // Each that fills keeps enough to be held by.
            const least = 34, scale = Math.min(1, (room - fills * least) / Math.max(1, used)), out = { scale: scale, list: [], spots: {} };
            const longs = S.Bars.share(room - fills * least, list.map(n => n !== "" && S.Bars.fills(n) ? -1 : one(n) * scale));
            let from = bar === "top" && !mirror ? 50 : 1;
            list.forEach((n, i) => { const long = longs[i] + (n !== "" && S.Bars.fills(n) ? least : 0); out.list.push(n); out.spots[n] = [from, long]; from += long; });
            return out;
        }
        readonly property var lieTop: lay("top")
        readonly property var lieRail: lay("rail")

        Rectangle { anchors.fill: parent; color: Theme.ink; border { width: 1; color: Theme.mix(Theme.dim, Theme.bone, 0.3) } }
        Rectangle { x: stage.mirror ? 0 : 49; y: stage.low ? stage.height - 32 : 31; width: stage.width - 49; height: 1; color: Theme.line }
        Rectangle { x: stage.mirror ? stage.width - 50 : 49; width: 1; height: stage.height; color: Theme.line }

        component Widget: Item {
            id: widget
            required property string modelData  // its bar and its name
            readonly property string bar: modelData.split(" ")[0]
            readonly property string name: modelData.split(" ")[1]
            readonly property bool high: bar === "rail"
            readonly property var lie: high ? stage.lieRail : stage.lieTop
            readonly property var spot: lie.spots[name] ?? [0, 0]
            readonly property bool lifted: name === root.held && bar === root.heldFrom
            readonly property bool chosen: (name === root.picked && bar === root.pickedFrom) || name === root.pickedFrom
            readonly property bool wants: root.held !== "" && root.over === name // the held one would go in it
            readonly property bool fills: S.Bars.fills(name)
            readonly property bool sky: name === "wallpaper"
            visible: !lifted
            x: high ? stage.barX : spot[0]; y: high ? spot[0] : stage.barY; width: high ? 48 : spot[1]; height: high ? spot[1] : 30
            Rectangle {
                visible: widget.fills; anchors { fill: parent; margins: widget.sky ? 0 : 2 } color: widget.sky ? Theme.mix(Theme.accent, Theme.ink, 0.7) : "transparent"; border { width: widget.sky ? 0 : 1; color: Theme.line }
                Glyph { anchors.centerIn: parent; width: 20; height: 20; rotation: widget.high && !widget.sky ? 90 : 0; name: widget.sky ? "app-picture" : "gap"; color: widget.sky ? Theme.mix(Theme.accent, Theme.ink, 0.2) : Theme.quiet }
            }
            Loader {
                active: !widget.fills; anchors.centerIn: parent
                sourceComponent: Item {
                    // One that is not there now still has a place, with its symbol.
                    readonly property real long: shape.empty ? 44 : shape.long
                    onLongChanged: stage.say(widget.modelData, long)
                    Component.onCompleted: stage.say(widget.modelData, long)
                    implicitWidth: widget.high ? 48 : long; implicitHeight: widget.high ? long : 30; scale: widget.lie.scale
                    Preview { id: shape; visible: !empty; anchors.fill: parent; name: widget.name; tall: widget.high; far: widget.high ? stage.mirror : stage.low; screen: stage.screen }
                    Glyph { visible: shape.empty; anchors.centerIn: parent; width: 20; height: 20; name: S.Widgets.about(widget.name)?.icon ?? "close"; color: Theme.quiet }
                }
            }
            Rectangle { visible: widget.wants; z: 6; anchors.fill: parent; color: Theme.acid; opacity: 0.5 }
            Rectangle { visible: widget.chosen || widget.wants || (hand.id === widget.modelData && root.held === ""); z: 5; anchors { fill: parent; margins: -2 } color: "transparent"; border { width: widget.chosen ? 3 : 1; color: widget.chosen ? Theme.acid : Theme.steel } }
        }
        Repeater { model: ScriptModel { values: S.Bars.top.map(n => "top " + n).concat(S.Bars.rail.map(n => "rail " + n)) } Widget {} }
        // Where the held one would land.
        Rectangle {
            readonly property var spot: !["top", "rail"].includes(root.over) ? null : (root.over === "top" ? stage.lieTop : stage.lieRail).spots[""] ?? null
            visible: root.held !== "" && spot !== null; color: "transparent"; border { width: 2; color: Theme.acid }
            x: root.over === "top" ? spot?.[0] ?? 0 : stage.barX; y: root.over === "top" ? stage.barY : spot?.[0] ?? 0; width: root.over === "top" ? spot?.[1] ?? 0 : 48; height: root.over === "top" ? 30 : spot?.[1] ?? 0
        }

        // ---- What is put away
        component Chip: Rectangle {
            id: chip
            property string name
            property bool lifted: false
            property string from: ""
            property bool slim: false
            readonly property color front: lifted ? Theme.ink : Theme.bone
            width: inside.width + 28; height: 44; color: lifted ? Theme.acid : Theme.tile
            border { width: !lifted && root.pickedFrom === from && root.picked === name ? 3 : 1; color: border.width === 3 ? Theme.acid : Theme.line }
            Row { id: inside; anchors.centerIn: parent; spacing: 8; Glyph { width: 20; height: 20; name: S.Widgets.about(chip.name)?.icon ?? "close"; color: chip.front } Small { visible: !chip.slim; y: 1; font { bold: true; pixelSize: 14 } color: chip.front; text: S.Widgets.title(chip.name) } }
        }
        readonly property real shelfY: low ? 786 : 812
        // What is put away, then what you can add.
        readonly property var shelved: S.Bars.away.map(n => " " + n).concat(S.Bars.adds.map(n => "new " + n))
        Row {
            id: shelf
            x: stage.mirror ? 24 : 84; y: stage.shelfY; spacing: 8
            Repeater {
                id: chips
                model: ScriptModel { values: stage.shelved }
                Row {
                    id: spot
                    required property string modelData
                    readonly property string from: modelData.split(" ")[0]
                    readonly property string name: modelData.split(" ")[1]
                    readonly property alias chip: inner
                    spacing: 10
                    // Each half starts with what it is.
                    Small { visible: text !== ""; y: 13; width: implicitWidth + (spot.from === "new" && S.Bars.away.length > 0 ? 26 : 0); horizontalAlignment: Text.AlignRight; text: spot.modelData === stage.shelved[0] && spot.from === "" ? "Put away" : spot.modelData === "new " + S.Bars.adds[0] ? "Add" : "" }
                    Chip { id: inner; name: spot.name; from: spot.from; slim: S.Bars.away.length > 4 && spot.from === ""; opacity: root.held === name && root.heldFrom === from ? 0.3 : 1 }
                }
            }
            Small { y: 13; text: S.Bars.away.length > 2 ? "" : "  Drag these onto a bar, or a widget off it" }
        }
        Rectangle { visible: root.held !== "" && !["", "new"].includes(root.heldFrom) && root.over === "" && !S.Bars.stay.includes(root.held); x: shelf.x - 10; y: stage.shelfY - 8; width: 1372 - 24; height: 60; color: "transparent"; border { width: 2; color: Theme.acid } }

        function find(x, y) {
            const along = y >= barY - 8 && y < barY + 40 && !(mirror ? x >= barX : x < 50), beside = x >= barX - 8 && x < barX + 56;
            for (const [bar, here, v] of [["top", along, x], ["rail", beside, y]]) {
                if (!here) continue;
                const lie = bar === "top" ? lieTop : lieRail, name = lie.list.find(n => n !== "" && v >= lie.spots[n][0] && v < lie.spots[n][0] + lie.spots[n][1]);
                if (name) return { name: name, bar: bar };
            }
            for (let i = 0; i < chips.count; i++) { const c = chips.itemAt(i), left = c ? shelf.x + c.x + c.chip.x : 0; if (c && x >= left && x < left + c.chip.width && y >= shelfY && y < shelfY + 44) return { name: c.name, bar: c.from }; }
            return null;
        }
        function aim(x, y) {
            root.heldX = x; root.heldY = y;
            const near = low ? y > barY - 40 : y < 74, beside = mirror ? x > barX - 40 : x < 90;
            const bar = near && S.Bars.takes("top", root.held, root.heldFrom) ? "top" : beside && S.Bars.takes("rail", root.held, root.heldFrom) ? "rail" : "";
            // Over the middle of a group, it goes in. Measured without the gap, which would push the group away.
            for (const b of near ? ["top"] : beside ? ["rail"] : []) {
                const lie = lay(b, true), v = b === "top" ? x : y;
                const into = lie.list.find(n => S.Bars.holds(n) && v > lie.spots[n][0] + lie.spots[n][1] * 0.2 && v < lie.spots[n][0] + lie.spots[n][1] * 0.8);
                if (into && S.Bars.takes(into, root.held, root.heldFrom)) { root.over = into; root.at = 99; return; }
            }
            root.over = bar;
            if (bar === "") return;
            const lie = bar === "top" ? lieTop : lieRail, v = bar === "top" ? x : y;
            root.at = lie.list.filter(n => n !== "" && lie.spots[n][0] + lie.spots[n][1] / 2 < v).length;
        }
        MouseArea {
            id: hand
            anchors.fill: parent; hoverEnabled: true
            property var start: null
            property real fromX: 0
            property real fromY: 0
            readonly property var below: stage.find(mouseX, mouseY)
            readonly property string id: containsMouse && below ? below.bar + " " + below.name : ""
            cursorShape: root.held !== "" ? Qt.ClosedHandCursor : below ? Qt.OpenHandCursor : Qt.ArrowCursor
            onPressed: mouse => { start = stage.find(mouse.x, mouse.y); fromX = mouse.x; fromY = mouse.y; }
            onPositionChanged: mouse => {
                if (!pressed || !start) return;
                if (root.held === "" && Math.abs(mouse.x - fromX) + Math.abs(mouse.y - fromY) > 8) { root.heldFrom = start.bar; root.held = start.name; }
                if (root.held !== "") stage.aim(mouse.x, mouse.y);
            }
            onReleased: { if (root.held !== "") root.drop(); else if (start) root.pick(start.name, start.bar); start = null; }
            onCanceled: { root.held = ""; root.over = ""; start = null; }
        }

        // ---- Everything about the one you clicked
        Item {
            x: stage.mirror ? 24 : 84; y: stage.low ? 14 : 46; width: 1352; height: 750
            opacity: root.held === "" ? 1 : 0.35
            Title { id: heading; font.pixelSize: 38; text: S.Widgets.title(root.picked); color: Theme.acid }
            Small { x: heading.implicitWidth + 22; y: 22; visible: x + width < moves.x - 12; text: root.pickedFrom === "new" ? "Not on a bar yet" : S.Bars.where(root.pickedFrom) }
            Row {
                anchors.right: parent.right; y: 4; spacing: 6
                readonly property var list: root.loose ? [] : S.Bars.list(root.pickedFrom)
                readonly property int now: list.indexOf(root.picked)
                readonly property bool made: S.Bars.made(root.picked)
                readonly property bool grouped: !root.loose && root.pickedFrom !== "top" && root.pickedFrom !== "rail"
                id: moves
                Press { visible: !root.loose; enabled: moves.now > 0; width: 40; height: 40; icon: root.pickedFrom === "rail" ? "chevron-up" : "chevron-left"; onPressed: S.Bars.shift(root.picked, root.pickedFrom, -1) }
                Press { visible: !root.loose; enabled: moves.now >= 0 && moves.now < moves.list.length - 1; width: 40; height: 40; icon: root.pickedFrom === "rail" ? "chevron-down" : "chevron-right"; onPressed: S.Bars.shift(root.picked, root.pickedFrom, 1) }
                Press { visible: moves.grouped; height: 40; text: "Take out"; onPressed: { const bar = S.Bars.bar(root.pickedFrom); if (S.Bars.out(root.picked, root.pickedFrom)) root.pickedFrom = S.Bars.list(bar).includes(root.picked) ? bar : ""; } }
                Press { visible: !root.loose && (moves.made || !S.Bars.stay.includes(root.picked)); height: 40; text: moves.made ? "Remove" : "Put away"; onPressed: root.move(root.picked, root.pickedFrom, "", 0) }
                Repeater {
                    model: ["top", "rail"].filter(b => root.picked !== "" && b !== root.pickedFrom && S.Bars.takes(b, root.picked, root.pickedFrom))
                    Press { required property string modelData; height: 40; text: (root.loose ? "Add to the " : "To the ") + (modelData === "top" ? "horizontal bar" : "vertical bar"); base: root.loose ? Theme.bone : Theme.tile; onPressed: root.move(root.picked, root.pickedFrom, modelData, undefined) }
                }
                Press { visible: root.picked.startsWith("own:"); height: 40; text: "What it runs"; onPressed: { S.Settings.aim = "own.widgets"; root.tab = "Your own"; } }
                Press { visible: !root.loose && !root.picked.startsWith("own:"); height: 40; text: "Edit on the bar"; onPressed: S.Widgets.editNamed(root.picked) }
                Press {
                    readonly property string to: S.Popouts.items.find(i => i.moduleId === root.picked)?.popout ?? ""
                    visible: !root.loose && to in S.Menus.all; height: 40; text: "Its submenu"; onPressed: { root.menu = to; root.tab = "Submenus"; }
                }
                Press { enabled: S.Widgets.touched.includes(root.picked); height: 40; visible: !root.adding; text: "Put it all back"; onPressed: S.Widgets.resetAll(root.picked) }
            }
            Small { visible: root.adding; y: 74; width: 640; wrapMode: Text.WordWrap; lineHeight: 1.4; text: root.about[root.picked] ?? "" }
            Column {
                visible: !root.adding
                y: 64; width: 640; spacing: 16
                Members { visible: Registry.kind(root.picked) === "group" || (root.picked === "drawer" && S.Bars.drawer); group: visible ? root.picked : ""; onWanted: name => root.pick(name, root.picked) }
                Column {
                    width: parent.width; visible: tiles.looks.length > 0
                    Title { height: 34; verticalAlignment: Text.AlignVCenter; text: "Look" }
                    Tiles { id: tiles; widget: root.picked; width: parent.width; screen: stage.screen; tall: (root.pickedFrom === "rail" || S.Bars.bar(root.pickedFrom) === "rail" || (root.loose && Registry.about(root.picked)?.native === "rail")) && S.Widgets.get(root.pickedFrom, "style") !== "folded" }
                }
                Group { widget: root.picked; title: S.Bars.made(root.picked) ? "How it looks" : "What it shows" }
            }
            Column {
                visible: !root.adding
                x: 712; y: 64; width: 640; spacing: 16
                Group { widget: root.picked; title: "When to show"; part: "when" }
                Lines { widget: root.picked }
                Group { widget: root.picked; title: S.Widgets.about(root.picked)?.warn ? "" : "Warnings"; part: "warn" }
                Group { widget: root.picked; title: "Clicks"; part: "click" }
            }
        }
        // Follows the pointer, over everything.
        Chip { visible: root.held !== ""; name: root.held; lifted: true; x: root.heldX - width / 2; y: root.heldY - 22 }
    }

    function drop() {
        const name = held, from = heldFrom, to = over, place = at;
        held = ""; over = "";
        if (to === "" && (from === "" || from === "new" || S.Bars.stay.includes(name))) return;
        move(name, from, to, place);
    }
    // Keeps showing the one that moved.
    function move(name, from, to, place) {
        const id = S.Bars.move(name, from === "new" ? "" : from, to, place);
        if (id === "") return;
        if (to === "" && S.Bars.made(id)) pick("clock", S.Bars.place("clock")); else pick(id, to);
    }
    // Undo can take away what is on show.
    readonly property bool lost: !loose && !S.Bars.list(pickedFrom).includes(picked)
    onLostChanged: if (lost) Qt.callLater(() => { if (!lost) return; if (S.Bars.made(picked)) pick("clock", S.Bars.place("clock")); else pick(picked, S.Bars.place(picked)); })
    readonly property bool adding: pickedFrom === "new"
    readonly property bool loose: pickedFrom === "" || adding
    readonly property var about: ({
        group: "Several widgets as one: side by side in one block, or folded behind a sign. Drag it onto a bar, then drag widgets onto it.",
        line: "A thin line between two widgets.",
        gap: "Empty room. Those that fill share what is left, so a widget between two of them sits in the middle.",
        wallpaper: "An opening onto the wallpaper, as long as there is room. Each bar can have one."
    })
}
