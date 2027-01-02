import QtQuick
import Quickshell
import qs.theme
import qs.config
import qs.components
import qs.modules.settings
import qs.services as S

// Both bars, and a page's worth of desktop to drop things on. One mouse area does all the dragging,
// so that moving a piece never takes away what is being held.
Item {
    id: root
    readonly property var icons: ({ menu: "logo", workspaces: "app-window", wallpaper: "app-picture", status: "awake", tray: "chevron-right", bluetooth: "bluetooth", servers: "server", volume: "volume", battery: "battery", notifications: "bell", music: "music", cpu: "app-settings", memory: "storage", temperature: "temperature", network: "wifi", weather: "rain", clock: "app-document" })
    readonly property var stay: ["menu", "workspaces"]
    readonly property var usableTop: Registry.usable(Config.bar.top, "top")
    readonly property var usableRail: Registry.usable(Config.bar.rail, "rail")
    readonly property var away: Object.keys(Registry.items).filter(n => missing(n).length > 0)
    function missing(name) { return Registry.items[name].bars.filter(b => !(b === "top" ? usableTop : usableRail).includes(name)); }

    // What is held, or was last clicked: its name and the bar it came from ("" for put away).
    property string held: ""
    property string heldFrom: ""
    property real heldX: 0
    property real heldY: 0
    property string picked: ""
    property string pickedFrom: ""
    // Where it would go: "top", "rail" or "", and at which place.
    property string over: ""
    property int at: 0

    // The screen being arranged, and where its bars are. The pieces are the same on all of them.
    property string screen: S.Settings.output?.name ?? ""
    property string profile: S.Sides.profile
    readonly property bool current: profile === S.Sides.profile
    Connections { target: S.Sides; function onProfileChanged() { root.profile = S.Sides.profile; } }
    Connections { target: Quickshell; function onScreensChanged() { if (!Quickshell.screens.some(s => s.name === root.screen)) root.screen = S.Settings.output?.name ?? ""; } }
    readonly property string topAt: S.Sides.at(profile, screen, "top")
    readonly property string railAt: S.Sides.at(profile, screen, "rail")
    readonly property bool low: topAt === "bottom"
    readonly property bool mirror: railAt === "right"
    // The rest of the page makes room.
    readonly property int dx: mirror ? -90 : 0
    readonly property int dy: low ? -60 : 0
    function size(name) { return 58 + Registry.items[name].title.length * 9; }
    // Where each piece is drawn. "" is the empty box for the one that is held.
    function lay(names, bar) {
        const top = bar === "top", list = names.filter(n => !(n === held && heldFrom === bar));
        if (held !== "" && over === bar) list.splice(at, 0, "");
        const room = top ? 1460 - 94 - 2 : 936 - 4, one = n => top ? size(n || held) : 62;
        const used = list.filter(n => n !== "wallpaper").reduce((a, n) => a + one(n) + 2, 0);
        let from = top ? (mirror ? 2 : 94) : 2;
        // With nothing to fill the space, the top bar keeps to the right, as the real one does.
        return list.map(n => { const long = n === "wallpaper" ? Math.max(60, room - used) : one(n), out = { name: n, bar: bar, x: top ? from : mirror ? 1370 : 2, y: !top ? from : low ? 876 : 2, w: top ? long : 88, h: top ? 58 : long }; from += long + 2; return out; });
    }
    readonly property var pieces: lay(usableTop, "top").concat(lay(usableRail, "rail"))
    readonly property var shelf: {
        let x = 0, y = 0; const out = [];
        for (const n of away) { const w = size(n); if (x + w > 628) { x = 0; y += 66; } out.push({ name: n, bar: "", x: 186 + dx + x, y: 522 + dy + y, w: w, h: 58 }); x += w + 8; }
        return out;
    }
    function find(x, y) { return pieces.concat(shelf).find(p => p.name !== "" && x >= p.x && x < p.x + p.w && y >= p.y && y < p.y + p.h) ?? null; }
    function aim(x, y) {
        heldX = x; heldY = y;
        const can = Registry.items[held].bars, taken = b => heldFrom !== b && (b === "top" ? usableTop : usableRail).includes(held);
        const near = low ? y > 846 : y < 90, beside = mirror ? x > 1330 : x < 130;
        over = near && (mirror ? x < 1366 : x > 94) && can.includes("top") && !taken("top") ? "top" : beside && can.includes("rail") && !taken("rail") ? "rail" : "";
        if (over === "") return;
        const along = over === "top" ? x : y, names = (over === "top" ? usableTop : usableRail).filter(n => !(n === held && heldFrom === over));
        const list = lay(names, over).filter(p => p.name !== "");
        at = list.filter(p => (over === "top" ? p.x + p.w / 2 : p.y + p.h / 2) < along).length;
    }
    function drop() {
        const name = held, from = heldFrom, to = over, place = at;
        held = ""; over = "";
        if (to === "" && (from === "" || stay.includes(name))) return;
        move(name, from, to, place);
    }
    function move(name, from, to, place) {
        const top = usableTop.filter(n => !(n === name && from === "top")), rail = usableRail.filter(n => !(n === name && from === "rail"));
        if (to === "top") top.splice(place, 0, name); else if (to === "rail") rail.splice(place, 0, name);
        Config.setAll([["bar.top", top], ["bar.rail", rail]]);
        picked = name; pickedFrom = to;
    }
    function shift(by) {
        const list = pickedFrom === "top" ? usableTop : usableRail, now = list.indexOf(picked), next = now + by;
        if (now >= 0 && next >= 0 && next < list.length) move(picked, pickedFrom, pickedFrom, next);
    }

    component Chip: Rectangle {
        id: chip
        property string name
        property bool tall: false
        property bool lifted: false
        property bool chosen: false
        readonly property bool fill: name === "wallpaper" && !lifted
        readonly property color front: lifted ? Theme.ink : Theme.bone
        color: lifted ? Theme.acid : fill ? Theme.mix(Theme.accent, Theme.ink, 0.6) : Theme.tile
        border { width: chosen ? 3 : 1; color: chosen ? Theme.acid : Theme.line }
        Row {
            visible: !chip.tall; anchors.centerIn: parent; spacing: 8
            Glyph { width: 22; height: 22; name: chip.name ? root.icons[chip.name] : "close"; color: chip.front }
            Small { y: 2; font { bold: true; pixelSize: 14 } text: chip.name ? Registry.items[chip.name].title : ""; color: chip.front }
        }
        Glyph { visible: chip.tall; x: 31; y: chip.height / 2 - 22; width: 26; height: 26; name: chip.name ? root.icons[chip.name] : "close"; color: chip.front }
        Small { visible: chip.tall; width: 88; horizontalAlignment: Text.AlignHCenter; y: chip.height / 2 + 10; font.pixelSize: 11; text: chip.name ? Registry.items[chip.name].title : ""; color: chip.front }
    }

    Rectangle { width: 1460; height: 936; color: Theme.ink; border { width: 2; color: Theme.mix(Theme.dim, Theme.bone, 0.3) } }
    Shot { x: root.mirror ? 2 : 92; y: root.low ? 2 : 62; width: 1366; height: 872; source: S.Settings.shot(0, true); raw: true; light: Theme.mix(Theme.tile, Theme.ink, 0.2); hot: Theme.mix(Theme.tile, Theme.bone, 0.1) }

    Block { x: 150 + root.dx; y: 130 + root.dy; width: 700; height: 772; color: Theme.ink; bottomRight: 40; outline: root.held !== "" && root.over === "" && !root.stay.includes(root.held) ? Theme.acid : "transparent" }
    Title { x: 186 + root.dx; y: 484 + root.dy; font.pixelSize: 21; text: root.away.length === 0 ? "Nothing is put away" : "Put away" }
    Small { x: 186 + root.dx; y: 744 + root.dy; width: 628; wrapMode: Text.Wrap; lineHeight: 1.35; text: "Drop a piece anywhere off the bars to hide it. The workspaces and the menu always stay, so that you always have them." }

    Repeater {
        model: root.pieces.concat(root.shelf)
        Item {
            id: piece
            required property var modelData
            opacity: (modelData.bar === "top" && root.topAt === "off") || (modelData.bar === "rail" && root.railAt === "off") ? 0.35 : 1
            x: modelData.x; y: modelData.y; width: modelData.w; height: modelData.h
            Rectangle { visible: piece.modelData.name === ""; anchors.fill: parent; color: "transparent"; border { width: 2; color: Theme.acid } }
            Chip { visible: piece.modelData.name !== "" && !(piece.modelData.name === root.held && root.heldFrom === piece.modelData.bar); anchors.fill: parent; name: piece.modelData.name; tall: piece.modelData.bar === "rail"; chosen: name !== "" && name === root.picked && piece.modelData.bar === root.pickedFrom }
        }
    }
    MouseArea {
        anchors.fill: parent; hoverEnabled: true
        property var start: null
        property real fromX: 0
        property real fromY: 0
        cursorShape: root.held !== "" ? Qt.ClosedHandCursor : root.find(mouseX, mouseY) ? Qt.OpenHandCursor : Qt.ArrowCursor
        onPressed: mouse => { start = root.find(mouse.x, mouse.y); fromX = mouse.x; fromY = mouse.y; }
        onPositionChanged: mouse => {
            if (!pressed || !start) return;
            if (root.held === "" && Math.abs(mouse.x - fromX) + Math.abs(mouse.y - fromY) > 8) { root.heldFrom = start.bar; root.held = start.name; }
            if (root.held !== "") root.aim(mouse.x, mouse.y);
        }
        onReleased: { if (root.held !== "") root.drop(); else if (start) { root.picked = start.name; root.pickedFrom = start.bar; } else root.picked = ""; start = null; }
        onCanceled: { root.held = ""; root.over = ""; start = null; }
    }

    Column {
        x: 186 + root.dx; y: 146 + root.dy; width: 628
        Option { path: "bar.topSize" }
        Option { path: "bar.railSize" }
        Option { path: "bar.spectrum" }
    }
    Press { x: 186 + root.dx; y: 826 + root.dy; height: 48; text: "Use Waybar instead"; onPressed: S.Settings.waybar() }
    Small { x: 390 + root.dx; y: 842 + root.dy; text: "Ctrl Alt W switches back" }
    // ---- Where the bars are, screen by screen
    Block {
        x: 880 + root.dx; y: 130 + root.dy; width: 540; height: 326; color: Theme.ink; bottomRight: 40
        Title { x: 28; y: 24; font.pixelSize: 21; text: "Where they are" }
        Row {
            anchors { right: parent.right; rightMargin: 28 } y: 16; spacing: 4; visible: screens.count > 1
            Repeater {
                id: screens
                model: Quickshell.screens
                Press { required property var modelData; height: 36; size: 13; text: S.Sides.title(modelData.name); selected: modelData.name === root.screen; onPressed: root.screen = modelData.name }
            }
        }
        Row {
            x: 28; y: 62; spacing: 4
            Repeater {
                model: [["On its own", "alone"], ["With a monitor", "docked"]]
                Press { required property var modelData; width: 240; height: 40; text: modelData[0] + (modelData[1] === S.Sides.profile ? ", now" : ""); selected: modelData[1] === root.profile; onPressed: root.profile = modelData[1] }
            }
        }
        component Place: Line {
            id: place
            property string bar
            property var options: []
            readonly property string at: S.Sides.at(root.profile, root.screen, bar)
            readonly property string start: S.Sides.initial(root.profile, root.screen, bar)
            // Its own square: green when this bar on this screen is not where it starts out.
            Rectangle {
                visible: place.at !== place.start; x: -18; y: 16; width: 10; height: 10; color: back.containsMouse ? Theme.bone : Theme.acid
                MouseArea { id: back; anchors { fill: parent; margins: -8 } hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: S.Sides.put(root.screen, place.bar, place.start, root.profile) }
            }
            Row {
                anchors { right: parent.right; verticalCenter: parent.verticalCenter } spacing: 4
                Repeater {
                    model: place.options
                    Press { required property var modelData; width: 84; height: 40; text: modelData[0]; selected: modelData[1] === place.at; onPressed: S.Sides.put(root.screen, place.bar, modelData[1], root.profile) }
                }
            }
        }
        Column {
            x: 28; y: 108; width: 484
            Place { name: "Horizontal bar"; note: "Clock and readings"; bar: "top"; options: [["Top", "top"], ["Bottom", "bottom"], ["Off", "off"]] }
            Place { name: "Vertical bar"; note: "Workspaces and bell"; bar: "rail"; options: [["Left", "left"], ["Right", "right"], ["Off", "off"]] }
        }
        Small {
            x: 28; y: 258; width: 460; wrapMode: Text.Wrap; lineHeight: 1.3
            readonly property bool none: root.topAt === "off" && root.railAt === "off"
            text: !root.current ? (root.profile === "docked" ? "Switches to this when you plug in another screen." : "Switches back to this when it is the only screen.") : none ? "No bars on this screen. Super I still brings you back here, and every other key works too."
                : root.railAt === "off" ? "Without it, notifications come in from the left edge. Keys still switch workspace." : root.topAt === "off" ? "Without it, Super C still opens the calendar." : "Panels, notifications and pages follow the bars."
        }
    }
    Block {
        x: 880 + root.dx; y: 470 + root.dy; width: 540; height: 220; color: Theme.bone; bottomRight: 40
        readonly property int high: S.Sides.size(root.screen, "top", root.profile)
        readonly property int broad: S.Sides.size(root.screen, "rail", root.profile)
        readonly property var about: Quickshell.screens.find(s => s.name === root.screen) ?? null
        id: room
        function share(a, b) { const w = about?.width ?? 1920, h = about?.height ?? 1080; return (w - b) * (h - a) / w / h; }
        Title { x: 28; y: 16; font.pixelSize: 21; text: "Left for your windows"; color: Theme.ink }
        Title { x: 24; y: 36; font.pixelSize: 100; text: (room.share(room.high, room.broad) * 100).toFixed(1) + "%"; color: Theme.ink }
        SegmentBar { x: 28; y: 150; width: 484; height: 24; count: 48; value: room.share(room.high, room.broad); color: Theme.ink; empty: Theme.mix(Theme.bone, Theme.ink, 0.2) }
        Small { x: 28; y: 184; width: 440; color: Theme.ink; text: "The horizontal bar takes " + ((1 - room.share(room.high, 0)) * 100).toFixed(1) + "%, the vertical " + ((1 - room.share(0, room.broad)) * 100).toFixed(1) + "%" }
    }
    Build {
        x: 880 + root.dx; y: 704 + root.dy; width: 540; height: 198; from: Qt.vector2d(0, 1)
        readonly property string name: root.held || root.picked
        shown: name !== ""
        Block {
            anchors.fill: parent; color: Theme.ink; outline: Theme.acid; bottomRight: 40
            Title { x: 28; y: 18; font.pixelSize: 40; text: Registry.items[root.held || root.picked]?.title ?? ""; color: Theme.acid }
            Small { x: 28; y: 70; text: root.held !== "" ? (root.over === "" ? (root.stay.includes(root.held) ? "This one always stays" : "Let go here to put it away") : "Let go to put it in the empty box") : root.pickedFrom === "" ? "Put away" : root.pickedFrom === "top" ? "On the horizontal bar" : "On the vertical bar" }
            Row {
                x: 28; y: 112; spacing: 8; visible: root.held === ""
                Press { visible: root.pickedFrom !== ""; height: 46; text: root.pickedFrom === "top" ? "Move left" : "Move up"; onPressed: root.shift(-1) }
                Press { visible: root.pickedFrom !== ""; height: 46; text: root.pickedFrom === "top" ? "Move right" : "Move down"; onPressed: root.shift(1) }
                Press { visible: root.pickedFrom !== "" && !root.stay.includes(root.picked); height: 46; text: "Put away"; base: Theme.bone; onPressed: root.move(root.picked, root.pickedFrom, "", 0) }
                Repeater {
                    model: root.pickedFrom === "" && root.picked !== "" ? root.missing(root.picked) : []
                    Press { required property string modelData; height: 46; text: modelData === "top" ? "Add to the horizontal bar" : "Add to the vertical bar"; base: Theme.bone; onPressed: root.move(root.picked, "", modelData, (modelData === "top" ? root.usableTop : root.usableRail).length) }
                }
            }
        }
    }
    // Follows the pointer, over everything.
    Chip { visible: root.held !== ""; name: root.held; lifted: true; width: root.held ? root.size(root.held) : 0; height: 58; x: root.heldX - width / 2; y: root.heldY - 29 }
}
