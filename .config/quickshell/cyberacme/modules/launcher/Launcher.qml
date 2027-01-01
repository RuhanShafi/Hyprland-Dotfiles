import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.theme
import qs.config
import qs.components
import qs.services as S

// The launcher, after the PS3's menu: categories run across, and what is in the chosen one runs down
// through it. It breaks in from the left, as the clipboard does from the right.
PanelWindow {
    id: root
    WlrLayershell.namespace: "cyberacme:launcher"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: S.Launcher.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; left: true; right: true; bottom: true }
    color: "transparent"
    mask: Region { item: S.Launcher.open ? all : null }

    Item {
        id: all
        anchors.fill: parent
        focus: true
        Keys.onPressed: event => {
            event.accepted = true;
            const l = S.Launcher, ctrl = event.modifiers & Qt.ControlModifier, plain = !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier));
            if (event.key === Qt.Key_Escape) { if (l.find !== "") l.search(""); else l.close(); }
            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) l.run(l.act);
            else if (event.key === Qt.Key_Backspace) { if (l.find === "") { if (l.group === 1) l.up(); } else l.search(ctrl ? l.find.replace(/\S+\s*$/, "") : l.find.slice(0, -1)); }
            else if (event.key === Qt.Key_Down) l.choose(l.chosen + 1 < l.list.length ? l.chosen + 1 : 0);
            else if (event.key === Qt.Key_Up) l.choose(l.chosen > 0 ? l.chosen - 1 : l.list.length - 1);
            else if (event.key === Qt.Key_Right) l.turn(1);
            else if (event.key === Qt.Key_Left) l.turn(-1);
            else if (event.key === Qt.Key_PageDown) l.choose(Math.min(l.list.length - 1, l.chosen + 8));
            else if (event.key === Qt.Key_PageUp) l.choose(Math.max(0, l.chosen - 8));
            else if (event.key === Qt.Key_Home) l.choose(0);
            else if (event.key === Qt.Key_End) l.choose(l.list.length - 1);
            else if (event.key === Qt.Key_Tab) l.nextAct(1);
            else if (event.key === Qt.Key_Backtab) l.nextAct(-1);
            else if (plain && event.text >= " " && event.text !== "\x7f") l.search(l.find + event.text);
        }
        MouseArea { anchors.fill: parent; onClicked: S.Launcher.close() }

        // Everything between the bars.
        Item {
            id: desk
            readonly property real fit: Math.min(1, root.height / 1080, root.width / 1700)
            readonly property string on: root.screen?.name ?? ""
            x: S.Sides.left(on); y: S.Sides.top(on); width: (root.width - x - S.Sides.right(on)) / fit; height: (root.height - y - S.Sides.bottom(on)) / fit
            scale: fit; transformOrigin: Item.TopLeft; clip: true

            WheelHandler { acceptedDevices: PointerDevice.AllDevices; onWheel: event => { if (Math.abs(event.angleDelta.x) > Math.abs(event.angleDelta.y)) S.Launcher.turn(event.angleDelta.x < 0 ? 1 : -1); else S.Launcher.choose(Math.max(0, Math.min(S.Launcher.list.length - 1, S.Launcher.chosen + (event.angleDelta.y < 0 ? 1 : -1)))); } }

            Torn {
                mirrored: true; width: 1640; height: parent.height; shown: S.Launcher.open
                Backdrop { anchors.fill: parent }
                Wave { y: 60; width: 1640; height: 540; turn: S.Launcher.group * 0.6 }
            }

            Build {
                width: 1100; height: prompt.height; cell: 8; from: Qt.vector2d(-1, 0); enter: 340; leave: 180
                shown: S.Launcher.open
                Prompt {
                    id: prompt
                    readonly property string best: S.Launcher.item?.name ?? ""
                    bottomRight: 34; room: 1100; typed: S.Launcher.find; hint: ["Type to run", "Type to find", "Type to find"][S.Launcher.group] ?? "Type to open"
                    rest: best.toLowerCase().startsWith(typed.toLowerCase()) ? best.slice(typed.length) : ""
                }
            }

            // The categories. The chosen one is always in the same place.
            Build {
                z: 1; y: 262; width: desk.width; height: 124; cell: 8; from: Qt.vector2d(-1, 0); enter: 380; leave: 200
                shown: S.Launcher.open
                Item {
                    x: 312 - S.Launcher.group * 104; height: 80
                    Behavior on x { enabled: Config.motion.enabled; NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                    Repeater {
                        model: S.Launcher.groups
                        Rectangle {
                            id: box
                            required property var modelData
                            required property int index
                            readonly property bool on: index === S.Launcher.group
                            readonly property int total: S.Launcher.totals[index] ?? 0
                            readonly property bool none: S.Launcher.text !== "" && total === 0
                            x: index * 104; width: 80; height: 80; color: on ? Theme.bone : Theme.ink; border { width: on ? 0 : 2; color: Theme.line }
                            Glyph { anchors.centerIn: parent; width: 38; height: 38; name: box.modelData.symbol; color: box.on ? Theme.ink : box.none ? Theme.dim : Theme.bone }
                            Rectangle {
                                visible: S.Launcher.text !== "" && box.total > 0
                                anchors { right: parent.right; top: parent.top } width: Math.max(26, number.implicitWidth + 12); height: 26; color: box.on ? Theme.ink : Theme.accent
                                Label { id: number; anchors.centerIn: parent; role: "display"; font.pixelSize: 14; text: box.total > 99 ? "99+" : box.total; color: box.on ? Theme.bone : Theme.ink }
                            }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: S.Launcher.turn(box.index - S.Launcher.group) }
                        }
                    }
                }
                Rectangle {
                    x: 312; y: 88; width: name.implicitWidth + 28 + (trail.text ? trail.width + 14 : 0); height: 34; color: Theme.ink
                    Label { id: name; x: 14; anchors.verticalCenter: parent.verticalCenter; role: "display"; font.pixelSize: 20; text: S.Launcher.groups[S.Launcher.group].name; elide: Text.ElideNone }
                    Label {
                        id: trail
                        x: name.x + name.implicitWidth + 14; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, 700); elide: Text.ElideLeft
                        font.pixelSize: 16; color: Theme.mix(Theme.quiet, Theme.bone, 0.4)
                        text: S.Launcher.group === 1 && S.Launcher.text === "" ? S.Launcher.short(S.Launcher.folder).replace(/^~/, "Home").split("/").filter(p => p).map(p => "/ " + p).join(" ") : ""
                    }
                }
            }

            // What is in it.
            Build {
                id: column
                x: 312; y: 140; width: 480; height: parent.height - y; cell: 8; from: Qt.vector2d(0, -1); enter: 340; leave: 200
                shown: S.Launcher.open
                Connections {
                    target: S.Launcher
                    property int last: S.Launcher.group
                    function onGroupChanged() { column.from = Qt.vector2d(S.Launcher.group > last ? 1 : -1, 0); last = S.Launcher.group; column.again(); }
                    function onFolderChanged() { if (S.Launcher.group === 1) { column.from = Qt.vector2d(1, 0); column.again(); } }
                    function onOpenChanged() { column.from = Qt.vector2d(0, -1); }
                }
                Item {
                    y: 252; width: 480
                    readonly property int first: Math.max(0, S.Launcher.chosen - 3)
                    readonly property var near: S.Launcher.list.slice(first, S.Launcher.chosen + 12)
                    id: rows
                    Repeater {
                        model: ScriptModel { values: rows.near.map(t => t.key) }
                        Thing { near: rows.near; first: rows.first }
                    }
                }
                Rectangle {
                    visible: S.Launcher.list.length === 0; y: 252; width: 480; height: 92; color: Theme.ink
                    Label { x: 20; y: 18; role: "display"; font.pixelSize: 26; text: S.Launcher.text !== "" ? "No matches here" : ["No commands", "Empty folder", "No open windows"][S.Launcher.group] ?? "No apps here" }
                    Label { x: 20; y: 56; font.pixelSize: 14; color: Theme.mix(Theme.quiet, Theme.bone, 0.4); text: S.Launcher.text !== "" ? "The numbers above show where there are some" : "Left and right change category" }
                }
            }

            // The chosen one, joined to its row.
            Build {
                x: 792; y: 392; width: 770; height: 560; cell: 10; from: Qt.vector2d(-1, 0); enter: 440; leave: 200
                shown: S.Launcher.open && S.Launcher.item !== null
                MouseArea { anchors.fill: parent }
                Rectangle { width: 770; height: 438; color: Theme.acid }
                Scene { x: 5; y: 5; width: 760 }
                Block {
                    y: 432; width: 770; height: 128; bottomRight: 44; color: Theme.acid
                    Label { x: 24; y: 14; width: 700; elide: Text.ElideMiddle; font.pixelSize: 16; text: S.Launcher.item ? S.Launcher.details(S.Launcher.item) : ""; color: Theme.ink }
                    Actions { x: 24; y: 52; width: 702; list: S.Launcher.acts.map(a => a.text); chosen: S.Launcher.act; onChoose: index => S.Launcher.act = index; onRun: index => S.Launcher.run(index) }
                }
            }
        }
    }
}
