import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.theme
import qs.config
import qs.components
import qs.services as S

// Every shortcut at once, on a keyboard. Each key lists all it does, and the style of a line says what to hold.
// Holding a modifier or typing a word dims the rest.
PanelWindow {
    id: root
    readonly property bool shown: S.Shortcuts.open && backingWindowVisible
    property int down: 0               // modifiers held now
    property int pointed: -1           // modifiers pointed at in the list
    property string find: ""
    property var over: null            // the shortcut under the pointer
    readonly property int filter: pointed >= 0 ? pointed : down > 0 ? down : -1
    readonly property int found: S.Shortcuts.all.filter(s => matches(s)).length

    WlrLayershell.namespace: "cyberacme:shortcuts"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: S.Shortcuts.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; left: true; right: true; bottom: true }
    color: "transparent"
    mask: Region { item: S.Shortcuts.open ? all : null }

    function matches(s) {
        if (filter >= 0 && s.mods !== filter) return false;
        if (find === "") return true;
        const words = (s.name + " " + s.about + " " + S.Shortcuts.modName(s.mods) + " " + s.key).toLowerCase();
        return find.toLowerCase().trim().split(/\s+/).every(w => words.includes(w));
    }
    readonly property bool narrowed: filter >= 0 || find !== ""

    // Key names as Hyprland knows them, what is printed on them, and their width.
    readonly property var rows: [
        [["escape", "Esc"], ["xf86audiomute", "@volume-muted"], ["xf86audiolowervolume", "@volume", 1, "-"], ["xf86audioraisevolume", "@volume", 1, "+"], ["xf86audiomicmute", "@microphone-off"],
         ["xf86kbdbrightnessdown", "@keyboard", 1, "-"], ["xf86kbdbrightnessup", "@keyboard", 1, "+"], ["xf86monbrightnessdown", "@brightness", 1, "-"], ["xf86monbrightnessup", "@brightness", 1, "+"],
         ["xf86audioprev", "@previous"], ["xf86audioplay", "@play"], ["xf86audionext", "@next"], ["print", "Print", 1.5], ["delete", "Delete", 1.5]],
        [["grave", "`"], ["1", "1"], ["2", "2"], ["3", "3"], ["4", "4"], ["5", "5"], ["6", "6"], ["7", "7"], ["8", "8"], ["9", "9"], ["0", "0"], ["minus", "-"], ["equal", "="], ["backspace", "Back", 2]],
        [["tab", "Tab", 1.5], ["q", "Q"], ["w", "W"], ["e", "E"], ["r", "R"], ["t", "T"], ["y", "Y"], ["u", "U"], ["i", "I"], ["o", "O"], ["p", "P"], ["bracketleft", "["], ["bracketright", "]"], ["backslash", "\\", 1.5]],
        [["caps_lock", "Caps", 1.75], ["a", "A"], ["s", "S"], ["d", "D"], ["f", "F"], ["g", "G"], ["h", "H"], ["j", "J"], ["k", "K"], ["l", "L"], ["semicolon", ";"], ["apostrophe", "'"], ["return", "Enter", 2.25]],
        [["#1", "Shift", 2.25], ["z", "Z"], ["x", "X"], ["c", "C"], ["v", "V"], ["b", "B"], ["n", "N"], ["m", "M"], ["comma", ","], ["period", "."], ["slash", "/"], ["#1", "Shift", 1.75], ["up", "↑"]],
        [["#4", "Ctrl"], ["#64", "Super", 1.25], ["#8", "Alt", 1.25], ["space", "Space", 6.5], ["altgr", "Alt Gr"], ["#4", "Ctrl"], ["left", "←"], ["down", "↓"], ["right", "→"]]
    ]
    readonly property var mice: ({ "mouse:272": "Drag", "mouse:273": "Right drag", "mouse_up": "Scroll down", "mouse_down": "Scroll up" })
    readonly property var printed: [].concat(...rows)
    readonly property var drawn: printed.map(k => k[0]).concat(Object.keys(mice))
    readonly property var others: S.Shortcuts.all.filter(s => !drawn.includes(s.key))
    // Groups in the list, most used first.
    readonly property var groups: {
        const count = {};
        for (const s of S.Shortcuts.all) count[s.mods] = (count[s.mods] ?? 0) + 1;
        return Object.keys(count).map(Number).sort((a, b) => (b & 64) - (a & 64) || (a === 0) - (b === 0) || count[b] - count[a]).map(m => ({ mods: m, count: count[m] }));
    }

    function rank(s) { return groups.findIndex(g => g.mods === s.mods); }

    component Entry: Tag {
        required property var modelData
        mods: modelData.mods; text: modelData.name
        lit: root.over === modelData || (root.find !== "" && root.matches(modelData))
        opacity: root.matches(modelData) ? 1 : 0.13
        Behavior on opacity { NumberAnimation { duration: Theme.quick } }
        HoverHandler { onHoveredChanged: if (hovered) root.over = parent.modelData; else if (root.over === parent.modelData) root.over = null }
    }

    Item {
        id: all
        anchors.fill: parent
        focus: true
        readonly property var bits: ({ [Qt.Key_Meta]: 64, [Qt.Key_Super_L]: 64, [Qt.Key_Super_R]: 64, [Qt.Key_Control]: 4, [Qt.Key_Alt]: 8, [Qt.Key_Shift]: 1 })
        Keys.onPressed: event => {
            event.accepted = true;
            if (event.key in bits) { root.down |= bits[event.key]; return; }
            if (event.key === Qt.Key_Escape) { if (root.find !== "") root.find = ""; else S.Shortcuts.close(); }
            else if (event.key === Qt.Key_Backspace) root.find = event.modifiers & Qt.ControlModifier ? "" : root.find.slice(0, -1);
            else if (!(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier)) && event.text >= " " && event.text !== "\x7f") root.find = (root.find + event.text).replace(/^\s+/, "");
        }
        Keys.onReleased: event => { if (event.key in bits) root.down &= ~bits[event.key]; }

        Build {
            anchors.fill: parent
            cell: 12; enter: 320; leave: 260; from: Qt.vector2d(0, -1); shown: root.shown
            Backdrop { anchors.fill: parent }
            MouseArea { anchors.fill: parent; onClicked: S.Shortcuts.close() }
        }

        Item {
            id: page
            width: 1920; height: 1080; anchors.centerIn: parent
            scale: Math.min(root.width / width, root.height / height)

            Build {
                x: 44; y: 36; width: 1832; height: 116
                cell: 8; from: Qt.vector2d(0, -1); enter: 420; leave: 180; shown: root.shown
                Label { role: "display"; font.pixelSize: 92; text: "Shortcuts" }
                // What is under the pointer, in full.
                Label {
                    x: 720; y: 22; width: 560; role: "display"; font.pixelSize: 22; color: root.over ? Theme.acid : Theme.bone
                    readonly property string keyName: root.over ? root.mice[root.over.key] ?? (root.printed.find(k => k[0] === root.over.key)?.[1] ?? root.over.key) : ""
                    text: root.over ? (S.Shortcuts.modName(root.over.mods) + " " + (keyName.startsWith("@") ? "" : keyName)).trim() || "On its own" : root.narrowed ? root.found + " of " + S.Shortcuts.all.length : S.Shortcuts.all.length + " in all"
                }
                Label { x: 720; y: 58; width: 560; font.pixelSize: 16; color: Theme.mix(Theme.quiet, Theme.bone, 0.4); text: root.over ? root.over.about : root.narrowed && root.found === 0 ? "Nothing matches" : "Hold Super, Shift, Ctrl or Alt to pick out its keys" }
                Find { x: 1318; y: 24; width: 514; text: root.find; hint: "Type to search" }
            }

            Repeater {
                model: root.rows
                Build {
                    id: line
                    required property var modelData
                    required property int index
                    x: 44; y: 180 + index * 143; width: 1552; height: 135
                    cell: 8; from: Qt.vector2d(0, 1); enter: 320 + index * 70; leave: 160 + index * 20; shown: root.shown
                    Repeater {
                        model: line.modelData
                        Block {
                            id: cap
                            required property var modelData
                            required property int index
                            readonly property real before: line.modelData.slice(0, index).reduce((sum, k) => sum + (k[2] ?? 1), 0)
                            readonly property var does: S.Shortcuts.all.filter(s => s.key === modelData[0]).sort((a, b) => root.rank(a) - root.rank(b))
                            readonly property int bit: modelData[0].startsWith("#") ? Number(modelData[0].slice(1)) : 0
                            readonly property bool held: bit > 0 && root.filter > 0 && (root.filter & bit) > 0
                            readonly property bool used: does.length > 0
                            readonly property bool on: used && does.some(s => root.matches(s))
                            readonly property color front: held ? Theme.ink : on ? (root.narrowed ? Theme.acid : Theme.bone) : Theme.dim
                            x: Math.round(before * 104); width: Math.round((modelData[2] ?? 1) * 104) - 8; height: line.height
                            color: held ? Theme.acid : used ? Theme.panel : Theme.ink
                            outline: held ? "transparent" : used ? Theme.mix(Theme.line, Theme.bone, on ? 0.22 : 0) : Theme.line
                            outlineWidth: held ? 0 : 1
                            bottomRight: used ? 0 : 12; topRight: used ? 14 : 0
                            Label {
                                x: 10; y: 4; role: "display"
                                font.pixelSize: cap.modelData[1].length > 1 ? 16 : cap.used ? 26 : 18
                                visible: !cap.modelData[1].startsWith("@"); text: cap.modelData[1]; color: cap.front
                            }
                            Row {
                                x: 10; y: 9; spacing: 6
                                visible: cap.modelData[1].startsWith("@")
                                Glyph { width: 26; height: 26; name: visible ? cap.modelData[1].slice(1) : "close"; color: cap.front }
                                Label { role: "display"; font.pixelSize: 20; text: cap.modelData[3] ?? ""; color: cap.front }
                            }
                            Column {
                                anchors { bottom: parent.bottom; bottomMargin: 5 } x: 5; spacing: 1
                                Repeater { model: cap.does; Entry { width: Math.min(cap.width - 10, 180) } }
                            }
                        }
                    }
                }
            }

            // Beside the keyboard: the mouse, and what each style means.
            Build {
                x: 1624; y: 180; width: 252; height: 850
                cell: 8; from: Qt.vector2d(0, 1); enter: 560; leave: 200; shown: root.shown
                Column {
                    width: parent.width; spacing: 6
                    Label { role: "display"; font.pixelSize: 20; text: "Hold"; height: 32 }
                    Repeater {
                        model: root.groups
                        Item {
                            id: group
                            required property var modelData
                            readonly property bool lit: root.filter === modelData.mods
                            width: 252; height: 34
                            Tag { width: 200; height: 34; mods: group.modelData.mods; lit: group.lit; text: S.Shortcuts.modName(group.modelData.mods) || "Nothing" }
                            Label { anchors { right: parent.right; verticalCenter: parent.verticalCenter } font.bold: true; text: group.modelData.count; color: group.lit ? Theme.acid : Theme.quiet }
                            HoverHandler { onHoveredChanged: if (hovered) root.pointed = group.modelData.mods; else if (root.pointed === group.modelData.mods) root.pointed = -1 }
                        }
                    }
                    Item { width: 1; height: 18 }
                    Label { role: "display"; font.pixelSize: 20; text: "Mouse"; height: 32 }
                    Repeater {
                        model: S.Shortcuts.all.filter(s => s.key in root.mice)
                        Item {
                            id: mouse
                            required property var modelData
                            width: 252; height: 30
                            Label { anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 14; text: root.mice[mouse.modelData.key]; color: root.matches(mouse.modelData) ? Theme.bone : Theme.dim }
                            Entry { modelData: mouse.modelData; x: 116; width: 136; height: 28 }
                        }
                    }
                    Item { width: 1; height: 18; visible: root.others.length > 0 }
                    Label { visible: root.others.length > 0; role: "display"; font.pixelSize: 20; text: "Other keys"; height: 32 }
                    Repeater {
                        model: root.others.slice(0, 5)
                        Item {
                            id: other
                            required property var modelData
                            width: 252; height: 30
                            Label { width: 110; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 14; text: other.modelData.key; color: root.matches(other.modelData) ? Theme.bone : Theme.dim }
                            Entry { modelData: other.modelData; x: 116; width: 136; height: 28 }
                        }
                    }
                }
            }
        }
    }
}
