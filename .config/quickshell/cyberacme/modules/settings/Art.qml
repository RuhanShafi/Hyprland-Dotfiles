import QtQuick
import qs.theme
import qs.config
import qs.components
import qs.services as S

// What a page changes, as a picture. `pad` is kept clear at the sides, where the notches are.
Item {
    id: root
    property string page: ""
    property real pad: 0
    readonly property real w: width
    readonly property real h: height
    clip: true
    Loader { anchors.fill: parent; sourceComponent: ({ Colours: colours, Bars: bars, Windows: windows, Overview: overview, Motion: motion, Typeface: type, Notifications: notes, Launcher: launcher, Lock: lock, Levels: levels, Shortcuts: shortcuts, Changes: changes })[root.page] ?? null }

    Component { id: colours; Column { Repeater { model: [Theme.accent, Theme.music, Theme.bone, Theme.acid, Theme.quiet, Theme.signal, Theme.line, Theme.tile]; Rectangle { required property color modelData; required property int index; width: root.w; height: root.h * [0.3, 0.16, 0.1, 0.05, 0.13, 0.03, 0.12, 0.11][index]; color: modelData } } } }
    Component {
        id: bars
        // Where they are on this screen, and how many pieces they hold.
        Item {
            id: desk
            readonly property bool above: S.Sides.on(S.Settings.screen, "top")
            readonly property bool beside: S.Sides.on(S.Settings.screen, "rail")
            readonly property bool low: S.Sides.of(S.Settings.screen, "top") === "bottom"
            readonly property bool far: S.Sides.of(S.Settings.screen, "rail") === "right"
            Shot { anchors.fill: parent; source: S.Settings.shot(0, true); cell: 4 }
            Rectangle { visible: desk.above; y: desk.low ? root.h - 30 : 0; width: root.w; height: 30; color: Theme.ink }
            Rectangle { visible: desk.beside; x: desk.far ? root.w - width : 0; width: root.pad + 36; height: root.h; color: Theme.ink }
            Row { visible: desk.above; x: desk.far || !desk.beside ? root.pad : root.pad + 46; y: desk.low ? root.h - 25 : 5; spacing: 4; Repeater { model: Config.bar.top.length; Rectangle { required property int index; width: 38; height: 20; color: index === Config.bar.top.length - 1 ? Theme.bone : Theme.dim } } }
            Column { visible: desk.beside; x: desk.far ? root.w - root.pad - 32 : root.pad + 4; y: desk.above && !desk.low ? 34 : 4; spacing: 4; Repeater { model: Config.bar.rail; Rectangle { required property string modelData; width: 28; height: modelData === "workspaces" ? 46 : 26; color: modelData === "menu" ? Theme.bone : modelData === "workspaces" ? Theme.acid : Theme.dim } } }
        }
    }
    Component {
        id: windows
        Item {
            Shot { anchors.fill: parent; source: S.Settings.shot(1, true); raw: true }
            Pane { x: root.pad + 6; y: 20; width: root.w - 2 * root.pad - 12; height: (root.h - 20 - Config.windows.between * 2) / 2; zoom: 2.4 }
            Pane { x: root.pad + 6; y: 20 + (root.h - 20 + Config.windows.between * 2) / 2; width: root.w - 2 * root.pad - 12; height: root.h / 2 + 40; zoom: 2.4; edge: Theme.steel }
        }
    }
    Component { id: overview; Item { Model { view: Config.overview.view; height: Math.max(root.h, root.w * 9 / 16); width: height * 16 / 9; x: (root.w - width) / 2; y: (root.h - height) / 2 } } }
    Component { id: motion; Build { still: true; seed: 0.37; amount: Config.motion.enabled ? 0.52 : 1; cell: 9; from: Qt.vector2d(0, 1); Image { anchors.fill: parent; fillMode: Image.PreserveAspectCrop; source: S.Settings.shot(2, true); asynchronous: true } } }
    Component { id: type; Rectangle { color: Theme.bone; Title { anchors.centerIn: parent; color: Theme.ink; text: "R7g"; font.pixelSize: Math.min(root.h * 0.6, (root.w - 2 * root.pad) / 2.2) } } }
    Component { id: notes; Item { Shot { anchors.fill: parent; source: S.Settings.shot(6, true) } Column { x: root.pad + 6; y: root.h * 0.12; spacing: 12; opacity: S.Notifications.silenced ? 0.35 : 1; scale: 0.76; transformOrigin: Item.TopLeft; Repeater { model: Config.notifications.popups; Note {} } } } }
    Component { id: launcher; Column { Repeater { model: 5; Shot { required property int index; width: root.w; height: root.h / 5; source: S.Settings.shot(index + 7, true); cell: 3 } } } }
    Component {
        id: lock
        Item {
            Shot { anchors.fill: parent; source: S.Settings.shot(3, true) }
            Title { x: root.pad + 12; y: root.h * 0.1; font.pixelSize: Math.min(root.h * 0.36, (root.w - 2 * root.pad - 24) / 3.7); text: Qt.formatTime(new Date(S.Settings.now), "HH:mm") }
            Rectangle { x: root.pad + 12; y: root.h * 0.7; width: root.w - 2 * root.pad - 24; height: 36; color: Theme.bone; Rectangle { width: 36; height: 36; color: Theme.acid; Glyph { anchors.centerIn: parent; width: 16; height: 16; name: "lock"; color: Theme.ink } } }
        }
    }
    // The hours of the day, coloured while the night light is on.
    Component { id: levels; Column { spacing: 4; Repeater { model: 24; Rectangle { required property int index; width: root.w; height: (root.h - 23 * 4) / 24; color: S.Settings.isNight(index * 60 + 30) ? Theme.accent : Theme.dim } } } }
    Component { id: shortcuts; Item { Board { bare: true; height: root.h * 0.8; width: height * 2.1; x: root.pad + 12; y: root.h * 0.1 } } }
    // Every setting there is, the changed ones in green.
    Component {
        id: changes
        Grid {
            id: every
            readonly property int total: S.Settings.all.length
            readonly property real cell: { let n = 4; while (n < 40 && Math.ceil(total / n) * root.w / n > root.h) n++; return Math.max(1, root.w / n); }
            columns: Math.round(root.w / cell)
            Repeater { model: S.Settings.all; Item { required property var modelData; width: every.cell; height: every.cell; Rectangle { anchors { fill: parent; margins: 3 } color: Config.differing.includes(parent.modelData.path) ? Theme.acid : Theme.dim } } }
        }
    }
}
