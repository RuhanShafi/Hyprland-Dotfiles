import QtQuick
import Quickshell
import qs.theme
import qs.config
import qs.components
import qs.services

// Lays out the sections of a submenu, in the order and sizes from services/Menus.qml, and lets you arrange them. Every
// panel here is one of these, with a component for each section in `parts`. A section gets its width, and says how
// tall it is with implicitHeight. One mouse area does all the dragging, so a section never loses what holds it.
Item {
    id: root
    required property string name
    property var parts: ({})
    property var gone: ({})            // sections with nothing to show right now, and when they have
    property var lacks: []             // sections this computer has no use for
    property color line: Theme.accent
    property bool embedded: false      // on the Bars page, where it is always being arranged
    property int began: 0              // how much there was to undo when that opened
    Component.onCompleted: { made = true; began = Config.past.length; }
    property real most: 1040           // room for all of it
    readonly property bool arranging: embedded || Menus.editing === name
    readonly property var about: Menus.all[name]
    readonly property var defs: about.parts
    readonly property var shape: Menus.shapes[name]
    property bool hangs: Popouts.panels[name].bar === "top" // the window it is in says

    // ---- What is where. While you drag or pull, `trial` and `trialSize` are ahead of what is saved.
    property var trial: null
    property var trialSize: null
    readonly property var order: trial ?? shape.cols
    readonly property var shown: order.map(ids => ids.filter(id => !lacks.includes(id) && (arranging || gone[id] === undefined)))
    property var heights: ({})
    // At once while it is being made, so that it opens at the right size. Later after everything has its new width.
    property bool made: false
    property var told: ({})
    function tell(id, tall) { told[id] = tall; if (made) Qt.callLater(hear); else hear(); }
    function hear() { if (Object.keys(told).some(id => told[id] !== heights[id])) heights = Object.assign({}, told); }
    function solid(id) { return defs[id].plate === true || defs[id].bleed === true; }
    function can(id, inner) {
        return Menus.sizes.map(s => s[1]).filter(s => s === "full" || Menus.spans[s] * (inner + 16) / 6 - 16 - (defs[id].plate ? 32 : 0) >= (defs[id].min ?? 140));
    }
    // The size you chose, or the next one it fits in.
    function fit(id, inner) {
        const want = trialSize?.id === id ? trialSize.size : shape.size[id];
        return can(id, inner).find(s => Menus.spans[s] >= Menus.spans[want]) ?? "full";
    }
    readonly property var plan: {
        const edit = arranging, two = about.cols.length > 1, out = { boxes: {}, lines: [], cols: [], width: 0, height: 0 };
        const used = shown.map((ids, c) => ({ ids: ids, c: c })).filter(c => c.ids.length > 0 || edit);
        used.forEach((col, n) => {
            const x = out.width, wide = two ? Math.max(about.least, ...col.ids.map(id => defs[id].col ?? 0)) : about.width;
            const left = x + (n === 0 && hangs ? 3 : 0), right = x + wide - (n === used.length - 1 ? 3 : 0), inner = wide - 48, unit = (inner + 16) / 6;
            const rows = [];
            let y = 0, before = false;
            for (const id of col.ids) {
                const size = fit(id, inner), span = Menus.spans[size], last = rows[rows.length - 1];
                const row = last && last.used + span <= 6 ? last : { used: 0, list: [] };
                if (row !== last) rows.push(row);
                row.list.push({ id: id, size: size, at: row.used, span: span }); row.used += span;
            }
            rows.forEach((row, r) => {
                const plates = row.list.filter(b => defs[b.id].plate), all = row.list.every(b => solid(b.id));
                const pad = edit ? 26 : plates.length > 0 ? Math.max(...plates.map(b => defs[b.id].pad ?? 14)) : 0, below = edit ? 10 : pad;
                const gap = edit ? (r === 0 ? 2 : 6) : Math.max(...row.list.map(b => r === 0 ? defs[b.id].head ?? (solid(b.id) ? 3 : 24) : defs[b.id].top ?? (solid(b.id) ? 4 : 24)));
                const rule = Math.max(0, ...row.list.map(b => defs[b.id].rule ?? 0));
                if (rule > 0 && r > 0 && !edit && !before) out.lines.push({ x: x + 24, y: y + gap - rule, w: inner, c: out.cols.length, r: r });
                y += gap; row.y = y; row.grows = row.list.some(b => defs[b.id].grow); row.tall = 0;
                for (const b of row.list) {
                    const d = defs[b.id], full = b.span === 6, flush = d.bleed && !edit, filled = d.plate && full && !edit;
                    b.x = flush ? left + (right - left) * b.at / 6 : filled ? left : x + 24 + b.at * unit;
                    b.w = flush ? (right - left) * b.span / 6 : filled ? right - left : b.span * unit - 16;
                    b.bx = d.plate ? (full ? x + 24 : b.x + 16) : b.x; b.bw = d.plate ? (full ? inner : b.w - 32) : b.w;
                    b.pad = flush ? 0 : pad; b.below = flush ? 0 : below; b.inner = inner; b.col = col.c; b.row = r;
                    row.tall = Math.max(row.tall, (heights[b.id] ?? 40) + b.pad + b.below);
                }
                y += row.tall; before = all;
            });
            const end = rows[rows.length - 1];
            y += edit ? 6 : end ? Math.max(...end.list.map(b => defs[b.id].foot ?? (solid(b.id) ? 3 : 24))) : 0;
            out.cols.push({ c: col.c, x: x, left: left, right: right, rows: rows, tall: y });
            out.width += wide; out.height = Math.max(out.height, y);
        });
        if (!edit && about.tall && used.length > 0) out.height = Math.max(out.height, about.tall);
        // What is left over goes to the last one in each column that can use it.
        for (const col of out.cols) {
            // One that fits stays in view while the other scrolls.
            const pin = col.tall <= space && out.height > space, more = (pin ? space : out.height) - col.tall, at = col.rows.map(r => r.grows).lastIndexOf(true);
            col.rows.forEach((row, r) => {
                if (at >= 0 && r === at) row.tall += more;
                if (at >= 0 && r > at) row.y += more;
                for (const b of row.list) out.boxes[b.id] = { x: Math.round(b.x), y: row.y, w: Math.round(b.w), h: row.tall, bx: Math.round(b.bx), by: row.y + b.pad, bw: Math.round(b.bw), bh: row.tall - b.pad - b.below, size: b.size, inner: b.inner, col: b.col, row: b.row, at: b.at, pin: pin };
            });
            if (at >= 0) for (const l of out.lines) if (out.cols[l.c] === col && l.r > at) l.y += more;
        }
        return out;
    }
    readonly property bool bare: Object.keys(plan.boxes).length === 0
    readonly property real headTall: arranging ? 66 : 0
    readonly property real footTall: arranging ? foot.height + 22 : 0
    readonly property real space: Math.max(200, most - headTall - footTall)
    function lie(b) { return b.y + (b.pin ? view.contentY : 0); }
    readonly property real tall: bare && !arranging ? 84 : plan.height
    implicitWidth: Math.max(arranging ? 560 : 0, plan.width || about.width)
    implicitHeight: headTall + Math.min(tall, space) + footTall

    // Sections build themselves when they move, but not while the whole submenu does.
    property bool settled: false
    Timer { interval: 400; running: true; onTriggered: root.settled = true }
    onArrangingChanged: { settled = false; calm.restart(); picked = ""; view.contentY = 0; if (!arranging) drop(true); }
    Timer { id: calm; interval: 400; onTriggered: root.settled = true }

    Flickable {
        id: view
        y: root.headTall; width: root.width; height: root.height - root.headTall - root.footTall; contentHeight: root.tall
        clip: root.arranging || contentHeight > height; interactive: contentHeight > height; boundsBehavior: Flickable.StopAtBounds
        // The second column stands on a lighter ground.
        Repeater {
            model: root.plan.cols.length > 1 ? 1 : 0
            Block {
                readonly property var col: root.plan.cols[1]
                readonly property string edge: root.hangs ? "" : Sides.of(Popouts.screen, "rail")
                x: col?.left ?? 0; y: root.hangs ? 0 : 3; width: (col?.right ?? 0) - x; height: Math.max(view.height, root.tall) - y - 3; color: Theme.panel
                topLeft: 0; topRight: root.hangs || root.arranging || edge === "right" ? 0 : Theme.cut - 2; bottomLeft: 0; bottomRight: 0
            }
        }
        Repeater { model: root.plan.lines.length; Rectangle { required property int index; readonly property var l: root.plan.lines[index] ?? { x: 0, y: 0, w: 0 }; x: l.x; y: l.y; width: l.w; height: 1; color: Theme.line } }
        Label { visible: root.bare && !root.arranging; x: 24; y: 30; font.pixelSize: 14; color: Theme.quiet; text: "Everything here is put away" }

        // Where the held one goes.
        Rectangle {
            readonly property var box: root.held !== "" && !root.shelved ? root.plan.boxes[root.held] ?? null : null
            visible: box !== null; x: (box?.x ?? 0) - 6; y: box ? root.lie(box) : 0; width: (box?.w ?? 0) + 12; height: box?.h ?? 0; color: Theme.ink; border { width: 2; color: Theme.acid }
            Label { anchors.centerIn: parent; width: parent.width - 20; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; font.pixelSize: 14; color: Theme.acid; text: "Let go to put it here" }
        }
        // An empty column, to drag something into.
        Repeater {
            model: root.arranging ? root.plan.cols.filter(c => c.rows.length === 0) : []
            Rectangle {
                required property var modelData
                x: modelData.x + 20; y: 2; width: modelData.right - modelData.x - 40; height: Math.max(120, root.tall - 8); color: "transparent"; border { width: 1; color: Theme.steel }
                Label { anchors.centerIn: parent; font.pixelSize: 14; color: Theme.quiet; text: "Drag a section here" }
            }
        }

        Repeater {
            id: slots
            model: ScriptModel { values: [].concat(...root.shown) }
            FocusScope {
                id: slot
                required property string modelData
                readonly property var d: root.defs[modelData]
                readonly property var box: root.plan.boxes[modelData] ?? { x: 0, y: 0, w: 10, h: 10, bx: 0, by: 0, bw: 10, bh: 10, col: 0, row: 0, at: 0 }
                readonly property bool lifted: root.held === modelData
                readonly property bool missing: root.arranging && root.gone[modelData] !== undefined
                x: lifted ? root.heldX - root.gripX : box.x; y: lifted ? root.heldY - root.gripY : root.lie(box); width: box.w; height: box.h; z: lifted ? 10 : 0
                focus: d.start === true
                // Rebuilt in its new place.
                readonly property string place: [box.col, box.row, box.at, box.size].join()
                onPlaceChanged: if (root.settled && root.arranging && !lifted) build.again()
                onLiftedChanged: if (!lifted && root.settled) build.again()
                Component.onCompleted: if (root.settled) build.again()

                Rectangle { visible: slot.d.plate === true && !root.arranging; anchors.fill: parent; color: box.col > 0 ? Theme.ink : Theme.panel }
                Rectangle { visible: root.arranging; anchors { fill: parent; leftMargin: -6; rightMargin: -6 } color: slot.lifted ? Theme.panel : slot.d.plate ? Theme.panel : Theme.ink; opacity: slot.lifted ? 0.94 : 1 }
                Build {
                    id: build
                    x: slot.box.bx - slot.box.x; y: slot.box.by - slot.box.y; width: slot.box.bw; height: slot.box.bh
                    amount: 1; still: !root.settled; from: Qt.vector2d(0, 1); enter: 220; enabled: !root.arranging
                    Loader {
                        id: body
                        width: slot.box.bw; height: slot.box.bh; focus: slot.d.start === true
                        sourceComponent: slot.missing ? stub : root.parts[slot.modelData] ?? null
                        onImplicitHeightChanged: root.tell(slot.modelData, implicitHeight)
                        Component.onCompleted: root.tell(slot.modelData, implicitHeight)
                        Component { id: stub; Item { implicitHeight: 40; Label { width: parent.width; x: slot.d.bleed ? 24 : 0; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 14; color: Theme.quiet; text: root.gone[slot.modelData] ?? "" } } }
                    }
                }
                Item {
                    id: outline
                    visible: root.arranging
                    readonly property bool chosen: root.picked === slot.modelData || slot.lifted
                    readonly property bool near: hand.under === slot.modelData && root.held === "" || (activeFocus && Popouts.keys)
                    anchors { fill: parent; leftMargin: -6; rightMargin: -6 }
                    activeFocusOnTab: root.arranging
                    Keys.onReturnPressed: root.picked = slot.modelData
                    Keys.onSpacePressed: root.picked = slot.modelData
                    Rectangle { anchors.fill: parent; color: "transparent"; border { width: outline.chosen ? 3 : root.embedded ? 2 : 1; color: outline.chosen ? Theme.acid : outline.near ? Theme.bone : Theme.steel } }
                    Rectangle { width: tag.implicitWidth + 16; height: 22; color: outline.chosen ? Theme.acid : outline.near ? Theme.bone : Theme.steel; Label { id: tag; x: 8; y: 3; font { bold: true; pixelSize: 13 } color: Theme.on(parent.color); text: slot.d.title } }
                    // Pull this to change the size.
                    Canvas {
                        visible: root.can(slot.modelData, slot.box.inner ?? 0).length > 1
                        anchors { right: parent.right; bottom: parent.bottom } width: 20; height: 20
                        readonly property color ink: outline.chosen ? Theme.acid : outline.near ? Theme.bone : Theme.steel
                        onInkChanged: requestPaint()
                        onPaint: { const g = getContext("2d"); g.reset(); g.fillStyle = ink; g.beginPath(); g.moveTo(20, 0); g.lineTo(20, 20); g.lineTo(0, 20); g.closePath(); g.fill(); }
                    }
                }
            }
        }

        MouseArea {
            id: hand
            width: view.width; height: Math.max(view.height, view.contentHeight); z: 20
            visible: root.arranging; enabled: visible; hoverEnabled: true; preventStealing: true
            property string start: ""
            property bool pulling: false
            property real fromX: 0
            property real fromY: 0
            readonly property string under: containsMouse ? root.find(mouseX, mouseY) : ""
            readonly property bool corner: under !== "" && root.corner(under, mouseX, mouseY)
            cursorShape: pulling || (corner && root.held === "") ? Qt.SizeFDiagCursor : root.held !== "" ? Qt.ClosedHandCursor : under ? Qt.OpenHandCursor : Qt.ArrowCursor
            onPressed: mouse => { start = root.find(mouse.x, mouse.y); fromX = mouse.x; fromY = mouse.y; pulling = start !== "" && root.corner(start, mouse.x, mouse.y); if (pulling) root.picked = start; }
            onPositionChanged: mouse => {
                if (!pressed || start === "") return;
                if (pulling) return root.pull(start, mouse.x);
                if (root.held === "" && Math.abs(mouse.x - fromX) + Math.abs(mouse.y - fromY) > 8) root.lift(start, fromX, fromY);
                if (root.held !== "") root.aim(mouse.x, mouse.y);
            }
            onReleased: { if (pulling) root.pulled(); else if (root.held !== "") root.drop(false); else root.picked = start === root.picked ? "" : start; start = ""; pulling = false; }
            onCanceled: { root.drop(true); start = ""; pulling = false; }
        }
        // More of it comes into view when you drag to an edge.
        Timer {
            interval: 16; repeat: true; running: root.held !== "" && view.contentHeight > view.height
            onTriggered: {
                const at = root.heldY - view.contentY, by = at < 40 ? -8 : at > view.height - 40 && !root.shelved ? 8 : 0, to = Math.max(0, Math.min(view.contentHeight - view.height, view.contentY + by));
                if (to !== view.contentY) { root.heldY += to - view.contentY; view.contentY = to; }
            }
        }
    }

    // ---- Dragging
    property string picked: ""
    property string held: ""
    property real heldX: 0
    property real heldY: 0
    property real gripX: 0
    property real gripY: 0
    property bool shelved: false       // held over what is put away
    function within(b, x, y) { return x >= b.x - 8 && x < b.x + b.w + 8 && y >= lie(b) - 3 && y < lie(b) + b.h + 3; }
    function find(x, y) { return Object.keys(plan.boxes).find(id => within(plan.boxes[id], x, y)) ?? ""; }
    function corner(id, x, y) { const b = plan.boxes[id]; return can(id, b.inner).length > 1 && x > b.x + b.w - 18 && y > lie(b) + b.h - 24; }
    function lift(id, x, y) {
        const b = plan.boxes[id];
        gripX = x - b.x; gripY = y - lie(b); heldX = x; heldY = y; picked = id; trial = shape.cols; held = id;
    }
    function aim(x, y) {
        heldX = x; heldY = y; shelved = y - view.contentY > view.height + 6;
        if (shelved) return;
        const col = plan.cols.find(c => x < c.right) ?? plan.cols[plan.cols.length - 1], ids = [].concat(...col.rows.map(r => r.list.map(b => b.id)));
        // Beside another one, left or right of its middle counts. Otherwise above or below.
        const on = ids.find(id => within(plan.boxes[id], x, y));
        if (on === held) return;
        // In the gap beside others it takes the size of the gap.
        const row = on ? null : col.rows.find(r => r.list.some(b => { const c = plan.boxes[b.id]; return b.id !== held && y >= lie(c) && y < lie(c) + c.h; }));
        const left = row ? 6 - row.list.reduce((n, b) => n + (b.id === held ? 0 : b.span), 0) : 0;
        const size = left > 0 ? can(held, row.list[0].inner).filter(s => Menus.spans[s] <= left).pop() : undefined;
        trialSize = size ? { id: held, size: size } : null;
        let before;
        if (on) { const b = plan.boxes[on], after = b.size === "full" ? y > lie(b) + b.h / 2 : x > b.x + b.w / 2; before = after ? ids[ids.indexOf(on) + 1] : on; }
        else before = ids.find(id => { const b = plan.boxes[id]; return y < lie(b) || (y < lie(b) + b.h && x < b.x); });
        if (before === held) before = ids[ids.indexOf(held) + 1];
        const next = Menus.placed(trial, held, col.c, before);
        if (!Config.same(next, trial)) trial = next;
    }
    function drop(cancel) {
        const id = held, to = trial, size = trialSize?.size;
        held = ""; trial = null; trialSize = null;
        if (id !== "" && !cancel) { if (shelved) { Menus.putAway(name, id); picked = ""; } else Menus.arrange(name, to, size ? { [id]: size } : {}); }
        shelved = false;
    }
    function pull(id, x) {
        const b = plan.boxes[id], list = can(id, b.inner), from = b.x, far = s => Math.abs(from + Menus.spans[s] * (b.inner + 16) / 6 - x);
        const size = list.slice().sort((a, c) => far(a) - far(c))[0];
        if (trialSize?.size !== size) trialSize = { id: id, size: size };
    }
    function pulled() { const t = trialSize; trialSize = null; if (t) Menus.resize(name, t.id, t.size); }

    // ---- Above and below it while you arrange
    Item {
        visible: root.arranging; width: root.width; height: 66
        Label { x: 24; y: 16; role: "display"; font.pixelSize: 30; text: root.about.title }
        Row {
            anchors { right: parent.right; rightMargin: 24 } y: 15; spacing: 6
            Press { height: 36; width: 80; text: "Undo"; enabled: Config.past.length > (root.embedded ? root.began : Menus.from); onPressed: Config.undo() }
            Press { height: 36; width: 84; text: "Reset"; enabled: Menus.touched(root.name); onPressed: Menus.reset(root.name) }
            Press { visible: !root.embedded; height: 36; width: 80; text: "Done"; base: Theme.bone; onPressed: Menus.editing = "" }
        }
    }
    Column {
        id: foot
        visible: root.arranging
        x: 24; y: root.height - height - 16; width: root.width - 48; spacing: 10
        readonly property var away: root.shape.away.filter(id => !root.lacks.includes(id))
        Rectangle { width: parent.width; height: 1; color: Theme.line }
        Item {
            width: parent.width; height: chips.y + chips.height
            Rectangle { visible: root.held !== ""; anchors { fill: parent; margins: -5 } color: root.shelved ? Theme.mix(Theme.acid, Theme.ink, 0.75) : "transparent"; border { width: 2; color: root.shelved ? Theme.acid : Theme.line } }
            Label { role: "display"; font.pixelSize: 16; text: "Put away" }
            Label { anchors.right: parent.right; y: 2; font.pixelSize: 13; color: Theme.quiet; text: root.held !== "" ? "Let go here to put it away" : foot.away.length > 0 ? "Click one to bring it back" : "Nothing. Drag a section here" }
            Flow {
                id: chips
                y: 26; width: parent.width; spacing: 6
                Repeater { model: ScriptModel { values: foot.away } Press { required property string modelData; icon: "add"; size: 13; text: root.defs[modelData].title; onPressed: { Menus.bringBack(root.name, modelData); root.picked = modelData; } } }
            }
        }
        Rectangle { width: parent.width; height: 1; color: Theme.line }
        // The one you clicked. Wraps when there is a lot to choose.
        Flow {
            id: tools
            width: parent.width; spacing: 6
            readonly property var d: root.defs[root.picked] ?? null
            readonly property var box: root.plan.boxes[root.picked] ?? null
            readonly property var can: box ? root.can(root.picked, box.inner) : []
            Label { visible: tools.d === null; width: parent.width; height: 34; verticalAlignment: Text.AlignVCenter; font.pixelSize: 14; color: Theme.quiet; text: "Drag to move, pull a corner to resize, click for more." }
            Label { visible: tools.d !== null; height: 34; rightPadding: 8; verticalAlignment: Text.AlignVCenter; role: "display"; font.pixelSize: 16; text: tools.d?.title ?? "" }
            Repeater {
                model: tools.can.length > 1 ? Menus.sizes.filter(s => tools.can.includes(s[1])) : []
                Press { required property var modelData; size: 13; implicitWidth: 62; text: modelData[0]; selected: tools.box?.size === modelData[1]; onPressed: Menus.resize(root.name, root.picked, modelData[1]) }
            }
            Press { visible: tools.d !== null; width: 34; icon: "chevron-left"; rotation: 90; onPressed: Menus.shift(root.name, root.picked, -1) }
            Press { visible: tools.d !== null; width: 34; icon: "chevron-left"; rotation: -90; onPressed: Menus.shift(root.name, root.picked, 1) }
            Repeater {
                model: tools.d?.options ?? []
                Loader {
                    id: one
                    required property var modelData
                    readonly property var value: Menus.get(root.name, root.picked, modelData.key)
                    sourceComponent: modelData.choices ? turns : words
                    // Goes through its choices in turn.
                    Component { id: turns; Press { size: 13; text: one.modelData.choices.find(c => c[1] === one.value)?.[0] ?? ""; onPressed: { const all = one.modelData.choices, at = all.findIndex(c => c[1] === one.value); Menus.set(root.name, root.picked, one.modelData.key, all[(at + 1) % all.length][1]); } } }
                    Component {
                        id: words
                        Rectangle {
                            width: 250; height: 34; color: Theme.bone; border { width: 3; color: input.activeFocus ? Theme.acid : Theme.bone }
                            Label { x: 12; anchors.verticalCenter: parent.verticalCenter; visible: input.text === ""; font.pixelSize: 13; color: Theme.dim; text: one.modelData.hint }
                            TextInput {
                                id: input
                                anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                                verticalAlignment: TextInput.AlignVCenter; clip: true; maximumLength: 120; activeFocusOnTab: true; selectByMouse: true
                                font { family: Theme.mono; pixelSize: 13; bold: true } color: Theme.ink; selectionColor: Theme.acid; selectedTextColor: Theme.ink
                                text: one.value
                                function keep() { const t = text.trim(); if (t !== one.value) Menus.set(root.name, root.picked, one.modelData.key, t); text = Qt.binding(() => one.value); }
                                onAccepted: { keep(); focus = false; }
                                onActiveFocusChanged: if (!activeFocus) keep()
                                Keys.onLeftPressed: event => event.accepted = cursorPosition === 0
                                Keys.onRightPressed: event => event.accepted = cursorPosition === length
                            }
                        }
                    }
                }
            }
            Press { visible: tools.d !== null; size: 13; text: "Put away"; danger: true; onPressed: { Menus.putAway(root.name, root.picked); root.picked = ""; } }
        }
    }

    // ---- In the corner of every submenu, where nothing else is
    Press {
        visible: !root.arranging
        anchors { right: parent.right; bottom: parent.bottom; rightMargin: 3; bottomMargin: 3 }
        readonly property bool wide: hovered || (activeFocus && Popouts.keys)
        width: wide ? 104 : 24; height: wide ? 32 : 24; bare: true; base: wide ? Theme.bone : "transparent"
        onPressed: Menus.edit(root.name)
        Glyph { x: parent.parent.wide ? 10 : 6; anchors.verticalCenter: parent.verticalCenter; width: parent.parent.wide ? 18 : 14; height: width; name: "arrange"; color: parent.parent.wide ? Theme.ink : Theme.steel }
        Label { visible: parent.parent.wide; x: 36; anchors.verticalCenter: parent.verticalCenter; font { bold: true; pixelSize: 14 } text: "Arrange"; color: Theme.ink }
    }
}
