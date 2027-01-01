import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.theme
import qs.config
import qs.components
import qs.services as S

// Clipboard history. It breaks in from the right, and leaves the window you will paste into.
PanelWindow {
    id: root
    WlrLayershell.namespace: "cyberacme:clipboard"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: S.Clipboard.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; left: true; right: true; bottom: true }
    color: "transparent"
    mask: Region { item: S.Clipboard.open ? all : null }

    // The wall: two columns, each new card under the shorter one. The font is monospaced,
    // so how tall a card will be is known before it exists.
    readonly property int wide: 356
    TextMetrics { id: small; font { family: Theme.mono; pixelSize: 15 } text: "0000000000" }
    function rows(text, most) {
        const fit = Math.max(1, Math.floor((wide - 30) / (small.advanceWidth / 10)));
        let count = 0;
        for (const line of text.trim().split("\n")) {
            let used = 0; count++;
            for (const word of line.split(" ")) {
                let need = word.length + (used > 0 ? 1 : 0);
                if (used > 0 && used + need > fit) { count++; used = 0; need = word.length; }
                while (need > fit) { count++; need -= fit; }
                used += need;
            }
            if (count >= most) return most;
        }
        return count;
    }
    readonly property var places: {
        const out = {}, ends = [0, 0];
        S.Clipboard.list.forEach((item, index) => {
            const kind = S.Clipboard.kind(item);
            const lines = kind === "code" ? Math.min(6, item.lines) : rows(kind === "files" ? S.Clipboard.names(item).join("\n") : item.text.trim().replace(/^https?:\/\/(www\.)?(?=\S+$)/i, ""), 4);
            const body = kind === "image" ? Math.round(Math.max(60, Math.min(420, wide * item.height / item.width))) : kind === "pictures" ? (item.pictures.length > 2 ? 236 : 116) : kind === "colour" ? 96 : kind === "secret" ? 58 : 14 + lines * (kind === "code" ? 18 : 22) + 12;
            const column = ends[1] < ends[0] ? 1 : 0;
            out[item.id] = { index: index, column: column, x: column * (wide + 10), y: ends[column], height: body + 34, rows: lines };
            ends[column] += body + 44;
        });
        out.end = Math.max(...ends);
        return out;
    }
    function step(dx, dy) {
        const now = places[S.Clipboard.current], ids = S.Clipboard.list.map(i => i.id);
        if (!now) return;
        const middle = id => places[id].y + places[id].height / 2, here = middle(S.Clipboard.current);
        const others = ids.filter(id => dx !== 0 ? places[id].column === now.column + dx : places[id].column === now.column && (middle(id) - here) * dy > 0);
        others.sort((a, b) => Math.abs(middle(a) - here) - Math.abs(middle(b) - here));
        if (others.length > 0) S.Clipboard.choose(others[0]);
    }

    Item {
        id: all
        anchors.fill: parent
        focus: true
        Keys.onPressed: event => {
            event.accepted = true;
            const c = S.Clipboard, ctrl = event.modifiers & Qt.ControlModifier, plain = !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier));
            if (event.key === Qt.Key_Escape) { if (c.find !== "") c.search(""); else c.close(); }
            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) c.enter();
            else if (event.key === Qt.Key_Backspace) c.search(ctrl ? c.find.replace(/\S+\s*$/, "") : c.find.slice(0, -1));
            else if (event.key === Qt.Key_Delete) { if (c.item) c.run(c.item, c.item.kind === "secret" ? "Forget" : "Delete"); }
            else if (event.key === Qt.Key_Down) root.step(0, 1);
            else if (event.key === Qt.Key_Up) root.step(0, -1);
            else if (event.key === Qt.Key_Right) root.step(1, 0);
            else if (event.key === Qt.Key_Left) root.step(-1, 0);
            else if (event.key === Qt.Key_Tab) c.nextAct(1);
            else if (event.key === Qt.Key_Backtab) c.nextAct(-1);
            else if (plain && c.find === "" && /^[1-9]$/.test(event.text)) { const item = c.list[Number(event.text) - 1]; if (item) c.run(item, c.actions(item)[0]); }
            else if (plain && event.text >= " " && event.text !== "\x7f") c.search(c.find + event.text);
        }
        MouseArea { anchors.fill: parent; onClicked: S.Clipboard.close() }

        // Everything between the bars.
        Item {
            id: desk
            readonly property real fit: Math.min(1, root.height / 1080, root.width / 1700)
            readonly property string on: root.screen?.name ?? ""
            x: S.Sides.left(on); y: S.Sides.top(on); width: (root.width - x - S.Sides.right(on)) / fit; height: (root.height - y - S.Sides.bottom(on)) / fit
            scale: fit; transformOrigin: Item.TopLeft; clip: true

            Torn { anchors.right: parent.right; width: 1500; height: parent.height; shown: S.Clipboard.open; Backdrop { anchors.fill: parent } }

            Build {
                anchors.right: parent.right; width: 740; height: prompt.height; cell: 8; from: Qt.vector2d(1, 0); enter: 340; leave: 180
                shown: S.Clipboard.open
                Prompt { id: prompt; anchors.right: parent.right; bottomLeft: 34; typed: S.Clipboard.find; hint: "Type to search" }
            }

            Build {
                x: desk.width - 754; y: 122; width: 742; height: parent.height - y; cell: 8; from: Qt.vector2d(1, 0); enter: 420; leave: 220
                shown: S.Clipboard.open
                MouseArea { anchors.fill: parent } // between the cards is not outside
                Item {
                    x: 10; width: 722; height: 30
                    readonly property int loose: S.Clipboard.all.filter(i => !i.pinned).length
                    Label { anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 14; color: Theme.mix(Theme.quiet, Theme.bone, 0.4); text: S.Clipboard.find === "" ? S.Clipboard.list.length + " copied" : S.Clipboard.list.length + " found" }
                    Label {
                        id: wipe
                        property bool sure: false
                        visible: parent.loose > 0; anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                        font { pixelSize: 14; underline: touch.containsMouse } color: sure ? Theme.signal : Theme.bone; text: sure ? "Click again to clear" : "Clear all but pinned"
                        MouseArea { id: touch; anchors { fill: parent; margins: -8 } hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onExited: wipe.sure = false; onClicked: if (wipe.sure) { wipe.sure = false; S.Clipboard.clear(); } else wipe.sure = true }
                    }
                }
                Item {
                    id: view
                    y: 32; width: 742; height: parent.height - y; clip: true
                    readonly property real most: Math.max(0, root.places.end + 20 - height)
                    property real at: 0        // how far down the wall
                    readonly property real past: Math.max(0, Math.min(most, at))
                    Behavior on at { enabled: Config.motion.enabled; NumberAnimation { duration: Theme.enter * 1.5; easing.type: Easing.OutCubic } }
                    function follow() {
                        const p = root.places[S.Clipboard.current];
                        if (!p || S.Clipboard.item === null) return;
                        if (p.y < past) at = Math.max(0, p.y - 60); else if (p.y + p.height + 20 > past + height) at = Math.min(most, p.y + p.height + 60 - height);
                    }
                    Connections { target: S.Clipboard; function onCurrentChanged() { view.follow(); } function onFindChanged() { view.at = 0; } }
                    WheelHandler { onWheel: event => view.at = Math.max(0, Math.min(view.most, view.past - event.angleDelta.y * 1.5)) }
                    Item {
                        x: 10; y: 8 - view.past
                        Repeater {
                            // Only those near what is in view.
                            model: ScriptModel { values: S.Clipboard.list.map(i => i.id).filter(id => { const p = root.places[id]; return p && p.y + p.height > view.past - 500 && p.y < view.past + view.height + 500; }) }
                            Card {
                                id: card
                                place: root.places[modelData] ?? null
                                x: place?.x ?? 0; y: place?.y ?? 0; width: root.wide; height: place?.height ?? 0
                                Behavior on y { enabled: Config.motion.enabled && S.Clipboard.open; NumberAnimation { duration: Theme.enter * 1.5; easing.type: Easing.OutCubic } }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: S.Clipboard.choose(card.modelData); onDoubleClicked: S.Clipboard.run(card.latest, S.Clipboard.actions(card.latest)[0]) }
                            }
                        }
                    }
                }
                Column {
                    visible: S.Clipboard.list.length === 0; x: 10; y: 60; spacing: 10
                    Label { role: "display"; font.pixelSize: 34; text: S.Clipboard.find === "" ? "Nothing copied yet" : "No matches" }
                    Label { font.pixelSize: 16; color: Theme.mix(Theme.quiet, Theme.bone, 0.4); text: S.Clipboard.find === "" ? "Copy text, a picture or a file and it shows here." : "Try fewer letters, or press Escape to see everything." }
                }
            }

            Build {
                x: desk.width - 1552; y: (desk.height - height) / 2; width: 780; height: preview.height + 20; cell: 10; from: Qt.vector2d(1, 0); enter: 460; leave: 200
                shown: S.Clipboard.open && S.Clipboard.item !== null
                MouseArea { anchors.fill: parent }
                Preview { id: preview; x: 10; y: 10; width: 760; visible: S.Clipboard.item !== null }
            }
        }
    }
}
