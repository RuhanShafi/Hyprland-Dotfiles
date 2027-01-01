import QtQuick
import qs.theme
import qs.config
import qs.components
import qs.modules.lock
import qs.modules.standby as Resting
import qs.services as S

// Moving, sizing and hiding what is on the lock screen and on Standby. The picture is the real thing, smaller.
// One mouse area does all of it, as on the Bars page. It is saved when you let go.
Item {
    id: root
    property string which: "lock"
    property var many: []              // what is chosen. More than one moves together
    readonly property string picked: many.length === 1 ? many[0] : ""
    readonly property var piece: picked ? S.Pieces.byId[picked] : null
    readonly property var chosen: picked ? S.Pieces.options(which, picked) : null
    readonly property var r: picked ? face.places.rects[picked] ?? null : null
    readonly property real wide: S.Settings.wide
    readonly property real high: S.Settings.tall
    readonly property real k: view.width / wide
    onWhichChanged: many = many.filter(id => S.Pieces.list(which).some(p => p.id === id))
    width: 1460; height: view.y + view.height + 24 + shelf.height + 20

    Title { font.pixelSize: 40; text: "Arrange" }
    Small { y: 52; text: root.which === "standby" && !S.Pieces.same ? "Drag anything on it. Standby has its own arrangement." : S.Pieces.same ? "Drag anything on it. Both screens follow, apart from the notifications." : "Drag anything on it. The lock screen has its own arrangement." }
    Row {
        anchors.right: parent.right; y: 14; spacing: 4
        Press { height: 42; text: "Lock screen"; selected: root.which === "lock"; onPressed: root.which = "lock" }
        Press { height: 42; text: "Standby"; selected: root.which === "standby"; onPressed: root.which = "standby" }
        Item { width: 20; height: 1 }
        Title { anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 17; rightPadding: 8; text: "Same on both" }
        Switch { anchors.verticalCenter: parent.verticalCenter; on: S.Pieces.same; onToggled: on => on ? S.Pieces.join() : S.Pieces.part() }
    }

    // ---- The screen
    property var held: null            // { hour: { x, y, size } } while they are moved
    property string over: ""
    property var guides: []            // what it lines up with: [down, at]
    function find(x, y) {
        // The smallest one there, so that nothing gets lost behind something large.
        let best = "", size = Infinity;
        for (const id in face.places.rects) { const r = face.places.rects[id]; if (!r.on || x < r.x || y < r.y || x > r.x + r.w || y > r.y + r.h || r.w * r.h >= size) continue; best = id; size = r.w * r.h; }
        return best;
    }
    // All of those on the piece of frame there.
    function crowd(x, y) {
        const places = face.places, p = places.plates.concat(places.songPlate ?? []).find(p => x >= p.a && x <= p.c && y >= p.b && y <= p.d);
        return p ? Object.keys(places.rects).filter(id => { const r = places.rects[id], mx = r.x + r.w / 2, my = r.y + r.h / 2; return r.on && mx > p.a && mx < p.c && my > p.b && my < p.d; }) : [];
    }
    // The box around the chosen ones.
    function box() {
        const list = many.map(id => face.places.rects[id]).filter(r => r && !r.hide);
        if (list.length === 0) return null;
        const x = Math.min(...list.map(r => r.x)), y = Math.min(...list.map(r => r.y));
        return { x: x, y: y, w: Math.max(...list.map(r => r.x + r.w)) - x, h: Math.max(...list.map(r => r.y + r.h)) - y, from: many.filter(id => !face.places.rects[id].hide).map(id => [id, face.places.rects[id].x - x, face.places.rects[id].y - y, S.Pieces.options(which, id).size]) };
    }
    // Moves that box to x, y, or next to there when that lines up with another piece or with the screen.
    function aim(me, x, y, free) {
        const all = face.places.rects, lines = [[24, wide - 24, wide / 2], [24, high - 24, high / 2]], out = [x, y], found = [];
        for (const other in all) if (!many.includes(other) && all[other].on) { const o = all[other]; lines[0].push(o.x, o.x + o.w, o.x + o.w / 2); lines[1].push(o.y, o.y + o.h, o.y + o.h / 2); }
        if (!free) for (const d of [0, 1]) {
            const size = d ? me.h : me.w; let near = 9, line = null;
            for (const l of lines[d]) for (const part of [0, size, size / 2]) { const off = l - part - out[d]; if (Math.abs(off) < Math.abs(near)) { near = off; line = l; } }
            if (line !== null) { out[d] += near; found.push([d === 0, line]); }
        }
        guides = found;
        const left = Math.max(0, Math.min(wide - me.w, out[0])), up = Math.max(0, Math.min(high - me.h, out[1])), next = {};
        for (const [id, dx, dy, size] of me.from) next[id] = { x: left + dx, y: up + dy, size: size };
        held = next;
    }
    // step: what Undo takes together with the change before it.
    function drop(step) {
        guides = []; if (!held) return;
        const next = {};
        for (const id in held) { const r = face.places.rects[id]; next[id] = { at: face.places.spot(id, r.x, r.y, r.w, r.h), size: held[id].size }; }
        S.Pieces.changeAll(which, next, step ?? "");
        held = null;
    }
    function resize(size) { const r = face.places.rects[picked]; S.Pieces.change(which, picked, Object.assign({ size: size }, chosen.at ? { at: again(r, size / chosen.size) } : {})); }
    // A new size keeps the middle where it is.
    function again(r, by) { const w = r.w * by, h = r.h * by; return face.places.spot(picked, Math.max(0, Math.min(wide - w, r.x + (r.w - w) / 2)), Math.max(0, Math.min(high - h, r.y + (r.h - h) / 2)), w, h); }
    function nudge(dx, dy) { const me = box(); if (!me) return; aim(me, me.x + dx, me.y + dy, true); drop("nudge" + many); }
    function centre() { const me = box(); if (!me) return; aim(me, (wide - me.w) / 2, me.y, true); drop(); }
    function hide() { const next = {}; for (const id of many) if (!S.Pieces.stays(which, id)) next[id] = { hide: true }; S.Pieces.changeAll(which, next, ""); }

    Rectangle { anchors { fill: view; margins: -3 } color: "transparent"; border { width: 3; color: view.activeFocus ? Theme.acid : Theme.bone } }
    FocusScope {
        id: view
        y: 92; width: 1060; height: Math.round(width * root.high / root.wide); clip: true
        activeFocusOnTab: true
        Keys.onPressed: event => {
            const by = event.modifiers & Qt.ShiftModifier ? 20 : 2, way = ({ [Qt.Key_Left]: [-by, 0], [Qt.Key_Right]: [by, 0], [Qt.Key_Up]: [0, -by], [Qt.Key_Down]: [0, by] })[event.key];
            if (root.many.length > 0 && way && !(event.modifiers & Qt.ControlModifier)) { root.nudge(way[0], way[1]); event.accepted = true; }
            else if (root.many.length > 0 && (event.key === Qt.Key_Delete || event.key === Qt.Key_Backspace)) { root.hide(); event.accepted = true; }
            else if (root.many.length > 0 && event.key === Qt.Key_Escape) { root.many = []; event.accepted = true; }
        }
        Stage {
            id: stage
            width: root.wide; height: root.high; scale: root.k; transformOrigin: Item.TopLeft
            phase: "here"; calm: true; keep: true
            source: S.Standby.source || S.Settings.shot(0, true); accent: S.Standby.accent
            floors: face.places.floors
            Face {
                id: face
                anchors.fill: parent
                which: root.which; output: S.Settings.output?.name ?? ""; from: S.Standby; arranging: true; held: root.held
                sign: root.which === "standby" ? "Standby, not locked" : "CyberAcme Systems"
                gate: root.which === "standby" ? plate : gate
                cards: root.which === "standby" ? cards : null
            }
        }
        Component { id: gate; Gate { turned: face.places.far } }
        Component { id: plate; Resting.Plate { sample: true; turned: face.places.far } }
        // Yours stay out of it.
        Component {
            id: cards
            Item {
                id: pile
                readonly property bool down: face.places.rects.cards?.down ?? false
                Repeater { model: Math.min(3, Math.floor(pile.height / 124)); Note { required property int index; width: 600; height: 116; y: pile.down ? index * 124 : pile.height - 116 - index * 124 } }
            }
        }
        Repeater { model: root.guides; Rectangle { required property var modelData; x: modelData[0] ? modelData[1] * root.k - 1 : 0; y: modelData[0] ? 0 : modelData[1] * root.k - 1; width: modelData[0] ? 2 : view.width; height: modelData[0] ? view.height : 2; color: Theme.acid } }
        component Mark: Rectangle {
            property string part
            readonly property var r: face.places.rects[part] ?? null
            visible: r !== null && r.on
            x: (r?.x ?? 0) * root.k - 3; y: (r?.y ?? 0) * root.k - 3; width: (r?.w ?? 0) * root.k + 6; height: (r?.h ?? 0) * root.k + 6
            color: "transparent"; border { width: 2; color: Theme.acid }
        }
        Mark { part: root.over; opacity: root.many.includes(part) ? 0 : 0.6 }
        Repeater { model: root.many.length > 1 ? root.many : []; Mark { required property string modelData; part: modelData } }
        Mark {
            id: mark
            part: root.picked
            // Pull this to size it. At the corner that faces the middle of the screen.
            Rectangle { id: grip; x: mark.r?.right ? -7 : parent.width - 7; y: (mark.r?.y ?? 0) + (mark.r?.h ?? 0) / 2 > root.high / 2 ? -7 : parent.height - 7; width: 14; height: 14; color: Theme.acid; border { width: 2; color: Theme.ink } }
        }
        MouseArea {
            id: mouse
            anchors.fill: parent; hoverEnabled: true
            property bool sizing: false
            property bool moving: false
            property var from: null
            function near(m) { if (!mark.visible) return false; const x = mark.x + grip.x + 7, y = mark.y + grip.y + 7; return Math.abs(m.x - x) < 14 && Math.abs(m.y - y) < 14; }
            cursorShape: moving ? Qt.ClosedHandCursor : sizing || near({ x: mouseX, y: mouseY }) ? ((mark.r?.right ?? false) === (grip.y < 0) ? Qt.SizeFDiagCursor : Qt.SizeBDiagCursor) : root.over ? Qt.OpenHandCursor : Qt.ArrowCursor
            onPressed: m => {
                view.forceActiveFocus(Qt.MouseFocusReason);
                sizing = near(m);
                const x = m.x / root.k, y = m.y / root.k, on = root.find(x, y);
                if (!sizing) {
                    // Shift adds one or takes it away. Pressing one of several moves all of them.
                    if (m.modifiers & Qt.ShiftModifier) { if (on) root.many = root.many.includes(on) ? root.many.filter(id => id !== on) : root.many.concat(on); }
                    else if (!on) root.many = root.crowd(x, y);
                    else if (!root.many.includes(on)) root.many = [on];
                }
                const r = root.box(); from = r ? { x: m.x, y: m.y, r: root.r, box: r, size: root.chosen?.size ?? 100, on: on } : null;
            }
            onPositionChanged: m => {
                if (!pressed) { root.over = root.find(m.x / root.k, m.y / root.k); return; }
                if (!from) return;
                const dx = (m.x - from.x) / root.k, dy = (m.y - from.y) / root.k, r = from.r;
                if (sizing) {
                    // The opposite corner stays where it is.
                    const left = r.right, up = r.y + r.h / 2 > root.high / 2, w = r.w + (left ? -dx : dx), h = r.h + (up ? -dy : dy);
                    const size = Math.max(50, Math.min(250, Math.round(from.size * Math.max(w / r.w, h / r.h) / 5) * 5)), by = size / from.size;
                    root.held = { [root.picked]: { x: left ? r.x + r.w * (1 - by) : r.x, y: up ? r.y + r.h * (1 - by) : r.y, size: size } };
                } else {
                    if (!moving && Math.abs(m.x - from.x) + Math.abs(m.y - from.y) < 6) return;
                    moving = true; root.over = "";
                    root.aim(from.box, from.box.x + dx, from.box.y + dy, m.modifiers & Qt.AltModifier);
                }
            }
            onReleased: m => {
                // Without moving, a press on one of several picks just that one.
                if (!moving && !sizing && from?.on && root.many.length > 1 && !(m.modifiers & Qt.ShiftModifier)) root.many = [from.on];
                root.drop(); moving = sizing = false; from = null; }
            onCanceled: { root.held = null; root.guides = []; moving = sizing = false; from = null; }
            onExited: if (!pressed) root.over = ""
        }
    }

    // ---- What is chosen
    Item {
        x: 1100; y: 86; width: 360; height: view.height
        // One choice about it, with the square that puts it back.
        component Choice: Line {
            id: choice
            property string key
            property var usual
            readonly property bool differs: root.chosen !== null && root.chosen[key] !== usual
            Rectangle {
                visible: choice.differs; x: -18; y: 16; width: 10; height: 10; color: back.containsMouse ? Theme.bone : Theme.acid
                MouseArea { id: back; anchors { fill: parent; margins: -8 } hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (choice.key === "size") root.resize(100); else S.Pieces.change(root.which, root.picked, { [choice.key]: undefined }) }
            }
        }
        component Pick: Press { property string value; width: 86; height: 36; size: 13; selected: root.chosen?.colour === value; onPressed: S.Pieces.change(root.which, root.picked, { colour: value }) }
        Column {
            visible: root.picked !== ""; width: 360
            Title { height: 52; font.pixelSize: 32; color: Theme.acid; text: root.picked ? S.Pieces.title(root.which, root.picked) : "" }
            Choice {
                readonly property bool stays: root.picked !== "" && S.Pieces.stays(root.which, root.picked)
                key: "hide"; usual: root.picked !== "" && S.Pieces.hides(root.which, root.picked); name: "Show it"
                note: stays ? (root.which === "standby" ? "Always, so you can tell them apart" : "Always, or you could not unlock") : root.picked === "song" && !Config.lock.music ? "Music is off for both, further up" : root.picked === "events" && Config.lock.events === "off" ? "Events are off for both, further up" : root.picked === "media" && !Config.lock.music ? "Music is off for both, further up" : root.picked === "song" && face.full ? "Steps aside for Media controls" : root.picked === "media" ? "While something plays" : root.picked === "switches" && root.which === "lock" ? "Anyone passing could press them" : root.picked === "song" ? "While something plays" : root.picked === "events" ? "While there are any" : ""
                Switch { visible: !parent.stays; anchors { right: parent.right; verticalCenter: parent.verticalCenter } on: !(root.chosen?.hide ?? false); onToggled: on => S.Pieces.change(root.which, root.picked, { hide: !on }) }
            }
            Choice {
                key: "size"; usual: 100; name: "Size"
                SegmentBar { anchors.verticalCenter: parent.verticalCenter; x: 90; width: 180; height: 20; count: 20; editable: true; wheel: false; step: 0.025; color: Theme.bone; empty: Theme.dim; value: ((root.held?.[root.picked]?.size ?? root.chosen?.size ?? 100) - 50) / 200; onMoved: share => root.resize(50 + Math.round(share * 40) * 5) }
                Title { anchors { right: parent.right; verticalCenter: parent.verticalCenter } font.pixelSize: 22; text: (root.held?.[root.picked]?.size ?? root.chosen?.size ?? 100) + "%" }
            }
            Choice {
                visible: root.picked !== "cards"; key: "plate"; usual: root.piece?.plate === true; name: "Frame behind it"; note: "Joins the edge when near it"
                Switch { anchors { right: parent.right; verticalCenter: parent.verticalCenter } on: root.chosen?.plate ?? false; onToggled: on => S.Pieces.change(root.which, root.picked, { plate: on }) }
            }
            Choice {
                visible: root.piece !== null && !root.piece.plain; height: 108; key: "colour"; usual: "auto"; name: "Colour"; note: root.chosen?.plate ? "Dark turns the frame light" : "Auto stands out on each picture"
                Row { y: 62; spacing: 4; Pick { text: "Auto"; value: "auto" } Pick { text: "Light"; value: "light" } Pick { text: "Dark"; value: "dark" } Pick { text: "Picture's"; value: "picture" } }
            }
            Choice {
                visible: root.picked === "cards"; key: "tall"; usual: 0; name: "Height"
                readonly property real now: root.r?.tall ?? 880
                SegmentBar { anchors.verticalCenter: parent.verticalCenter; x: 90; width: 180; height: 20; count: 20; editable: true; wheel: false; step: 0.05; color: Theme.bone; empty: Theme.dim; value: (parent.now - 200) / (root.high - 400); onMoved: share => S.Pieces.change(root.which, root.picked, { tall: 200 + Math.round(share * (root.high - 400) / 20) * 20 }) }
                Title { anchors { right: parent.right; verticalCenter: parent.verticalCenter } font.pixelSize: 22; text: Math.round(parent.now) }
            }
            Choice {
                visible: root.picked === "cards"; key: "down"; usual: false; name: "New ones push"
                Row {
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter } spacing: 4
                    Press { width: 84; height: 36; text: "Up"; selected: !(root.chosen?.down ?? false); onPressed: S.Pieces.change(root.which, root.picked, { down: false }) }
                    Press { width: 84; height: 36; text: "Down"; selected: root.chosen?.down ?? false; onPressed: S.Pieces.change(root.which, root.picked, { down: true }) }
                }
            }
            Option { visible: root.picked === "timer"; path: "focus.minutes"; note: "" }
            Option { visible: root.picked === "timer"; path: "focus.rest"; note: "" }
            Item { width: 1; height: 16 }
            Row {
                spacing: 4
                Press { height: 42; text: "Centre it"; enabled: root.r !== null && !root.r.hide; onPressed: root.centre() }
                Press { height: 42; text: "Put back"; enabled: root.picked !== "" && S.Pieces.changed(root.which, root.picked); onPressed: S.Pieces.restore(root.which, [root.picked]) }
            }
        }
        Column {
            visible: root.many.length > 1; width: 360; spacing: 16
            Title { height: 36; font.pixelSize: 32; color: Theme.acid; text: root.many.length + " pieces" }
            Small { width: 360; wrapMode: Text.Wrap; lineHeight: 1.35; font.pixelSize: 15; color: Theme.bone; text: root.many.map(id => S.Pieces.title(root.which, id)).join(", ") }
            Small { width: 360; wrapMode: Text.Wrap; lineHeight: 1.35; text: "They move together. Click one to have only that, or hold Shift to add another or leave one out." }
            Row {
                spacing: 4
                Press { height: 42; text: "Centre them"; onPressed: root.centre() }
                Press { height: 42; text: "Hide"; onPressed: root.hide() }
                Press { height: 42; text: "Put back"; enabled: root.many.some(id => S.Pieces.changed(root.which, id)); onPressed: S.Pieces.restore(root.which, root.many) }
            }
        }
        Column {
            visible: root.many.length === 0; width: 360; spacing: 16
            Title { height: 36; font.pixelSize: 32; text: "Pick a piece" }
            Small { width: 360; wrapMode: Text.Wrap; lineHeight: 1.35; font.pixelSize: 15; color: Theme.bone; text: "Drag it to move it, and pull its corner to size it. It lines up with the others as it gets near them. Hold Alt to place it freely." }
            Small { width: 360; wrapMode: Text.Wrap; lineHeight: 1.35; text: "Grab the dark frame around a few of them to move those together." }
            Small { width: 360; wrapMode: Text.Wrap; lineHeight: 1.35; text: "The arrow keys move it a little, with Shift further. Delete hides it, and Ctrl Z takes back the last change." }
            Small { visible: face.places.far; width: 360; wrapMode: Text.Wrap; lineHeight: 1.35; text: "Everything turns over with the vertical bar. Moved to the left, it all moves with it." }
        }
        Column {
            anchors.bottom: parent.bottom; spacing: 4
            Press { visible: !S.Pieces.same; height: 42; text: root.which === "lock" ? "Copy from Standby" : "Copy from the lock screen"; onPressed: S.Pieces.copy(root.which) }
            Row {
                spacing: 4
                Press { height: 42; text: "Another picture"; onPressed: S.Standby.change() }
                Press { height: 42; text: "Put all back"; enabled: S.Pieces.any(root.which); onPressed: S.Pieces.restoreAll(root.which) }
            }
        }
    }

    // Every piece, also the ones you cannot see now.
    Flow {
        id: shelf
        y: view.y + view.height + 24; width: 1460; spacing: 4
        Repeater {
            model: S.Pieces.list(root.which)
            Press {
                id: chip
                required property var modelData
                readonly property bool away: S.Pieces.options(root.which, modelData.id).hide
                height: 38; size: 13; text: S.Pieces.title(root.which, modelData.id) + (away ? ", hidden" : ""); selected: root.many.includes(modelData.id); base: away ? Theme.panel : Theme.tile
                onPressed: root.many = selected && root.many.length === 1 ? [] : [modelData.id]
                Rectangle { visible: S.Pieces.changed(root.which, chip.modelData.id); anchors.right: parent.right; width: 8; height: 8; color: chip.selected ? Theme.ink : Theme.acid }
            }
        }
    }
}
