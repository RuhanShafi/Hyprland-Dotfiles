import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.theme
import qs.config
import qs.components
import qs.services as S

// The settings menu, beside the bars so that you see them change. services/Settings.qml says what is in it.
PanelWindow {
    id: root
    WlrLayershell.namespace: "cyberacme:settings"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: S.Settings.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; left: true; right: true; bottom: true }
    color: "transparent"
    mask: Region { item: S.Settings.open ? desk : null }

    readonly property var belt: front.item

    Item {
        id: all
        anchors.fill: parent
        focus: true
        // Whatever had the keys is gone with its page.
        Connections { target: S.Settings; function onPageChanged() { all.forceActiveFocus(); } function onFindChanged() { all.forceActiveFocus(); } }
        function step(event, by) {
            // From one control to the next.
            if (all.activeFocus) { S.Popouts.keys = true; all.nextItemInFocusChain(by > 0).forceActiveFocus(Qt.TabFocusReason); return; }
            all.Window.activeFocusItem.nextItemInFocusChain(by > 0).forceActiveFocus(Qt.TabFocusReason);
        }
        Keys.onPressed: event => {
            const s = S.Settings, key = event.key, ctrl = event.modifiers & Qt.ControlModifier, plain = !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier));
            const finding = s.find !== "", front = s.page < 0 && !finding, digit = plain && /^[0-9]$/.test(event.text) ? (Number(event.text) + 9) % 10 : -1;
            event.accepted = true;
            if (key === Qt.Key_Escape) { if (finding) s.search(""); else if (s.page >= 0 && !all.activeFocus && S.Popouts.keys) { S.Popouts.keys = false; all.forceActiveFocus(); } else if (s.page >= 0) s.show(-1); else s.close(); }
            else if (ctrl && key === Qt.Key_Z) Config.undo();
            else if (key === Qt.Key_Tab || key === Qt.Key_Backtab) {
                if (finding) s.act = (s.act + (key === Qt.Key_Tab ? 1 : -1) + s.acts.length) % Math.max(1, s.acts.length);
                else if (!front) { S.Popouts.keys = true; event.accepted = false; }
            }
            else if (key === Qt.Key_Return || key === Qt.Key_Enter) { if (finding) s.acts[s.act]?.run(); else if (front) s.show(s.tile); else s.pages[s.page].go?.(); }
            else if (key === Qt.Key_Down) { if (finding) { s.act = 0; s.hit = Math.max(0, Math.min(s.hits.length - 1, s.hit + 1)); } else if (front) root.belt?.climb(1); else step(event, 1); }
            else if (key === Qt.Key_Up) { if (finding) { s.act = 0; s.hit = Math.max(0, s.hit - 1); } else if (front) root.belt?.climb(-1); else step(event, -1); }
            else if (key === Qt.Key_Right || key === Qt.Key_Left) {
                const by = key === Qt.Key_Right ? 1 : -1;
                if (front) root.belt?.step(by);
                // The pages turn, unless you are in the middle of one.
                else if (!finding && (all.activeFocus || ctrl)) s.turn(by);
                else if (!finding) step(event, by);
                else if (finding && s.item?.kind === "slide") s.nudge(s.item.path, by);
                else if (finding) s.act = Math.max(0, Math.min(s.acts.length - 1, s.act + by));
            }
            else if (key === Qt.Key_PageDown || key === Qt.Key_PageUp) { const by = key === Qt.Key_PageDown ? 1 : -1; if (front) root.belt?.step(by); else if (!finding) s.turn(by); }
            else if (key === Qt.Key_Backspace) { if (finding) s.search(ctrl ? s.find.replace(/\S+\s*$/, "") : s.find.slice(0, -1)); }
            else if (digit >= 0 && !finding) s.show(digit);
            else if (plain && event.text > " " && event.text !== "\x7f" || (finding && event.text === " ")) { if (s.page >= 0) s.show(-1); s.search(s.find + event.text); }
        }

        Item {
            id: desk
            readonly property real fit: Math.min(1, height / 1036, width / 1850)
            readonly property string on: root.screen?.name ?? ""
            x: S.Sides.left(on); y: S.Sides.top(on); width: root.width - x - S.Sides.right(on); height: root.height - y - S.Sides.bottom(on); clip: true
            Item {
                width: desk.width / desk.fit; height: desk.height / desk.fit; scale: desk.fit; transformOrigin: Item.TopLeft
                MouseArea { anchors.fill: parent }
                // Its edge stays torn, so it reaches past the screen.
                Torn { id: back; width: parent.width + 2 * depth; height: parent.height; mirrored: true; shown: S.Settings.open; Backdrop { width: back.width - 2 * back.depth; height: back.height } }
                component Part: Build {
                    id: part
                    property alias source: loader.source
                    anchors.fill: parent; cell: 8; from: Qt.vector2d(0, 1); enter: 380; leave: 200
                    visible: shown || !gone
                    Loader { id: loader; anchors.fill: parent; active: part.shown || !part.gone }
                }
                // These come and go blade by blade, so they only need to know how far along they are.
                component Stage: Item {
                    id: ring
                    property bool shown: false
                    property string source
                    property real amount: 0
                    readonly property Item item: loader.item
                    anchors.fill: parent; visible: amount > 0
                    onShownChanged: run()
                    Component.onCompleted: if (shown) run()
                    function run() {
                        going.stop();
                        if (!Config.motion.enabled) { amount = shown ? 1 : 0; return; }
                        going.to = shown ? 1 : 0;
                        going.duration = Math.max(1, (shown || S.Settings.open ? 560 : 300) * Config.motion.speed * Math.abs(going.to - amount));
                        going.start();
                    }
                    NumberAnimation { id: going; target: ring; property: "amount" }
                    Loader { id: loader; anchors.fill: parent; active: ring.shown || ring.amount > 0; source: ring.source; onLoaded: item.amount = Qt.binding(() => ring.amount) }
                }
                Stage { id: front; source: "Front.qml"; shown: S.Settings.open && S.Settings.page < 0 && S.Settings.find === "" }
                Part { source: "Finding.qml"; shown: S.Settings.open && S.Settings.page < 0 && S.Settings.find !== "" }
                Stage { source: "Frame.qml"; shown: S.Settings.open && S.Settings.page >= 0 }
            }
        }
    }
}
