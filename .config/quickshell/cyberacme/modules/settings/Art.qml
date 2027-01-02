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

    component Photo: Image { property int shot: 0; asynchronous: true; mipmap: true; fillMode: Image.PreserveAspectCrop; sourceSize.width: Math.max(900, Math.ceil(root.h * 16 / 9)); source: S.Settings.photo(shot) }

    // The colours in use, by name.
    Component {
        id: colours
        Column {
            Repeater {
                model: [["Accent", Theme.accent, 0.26], ["Music", Theme.music, 0.17], ["Bone", Theme.bone, 0.12], ["Focus", Theme.acid, 0.12], ["Quiet", Theme.quiet, 0.12], ["Alarm", Theme.signal, 0.09], ["Tile", Theme.tile, 0.12]]
                Rectangle {
                    required property var modelData
                    width: root.w; height: root.h * modelData[2]; color: modelData[1]
                    Title { x: root.pad + 16; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 17; text: parent.modelData[0]; color: Theme.on(parent.modelData[1]) }
                    Small { anchors { right: parent.right; rightMargin: root.pad + 16; verticalCenter: parent.verticalCenter } text: String(parent.modelData[1]).toUpperCase(); color: Theme.on(parent.modelData[1]) }
                }
            }
        }
    }
    // Your bars, where they are on this screen.
    Component {
        id: bars
        Item { MiniBars { width: Math.max(root.w, S.Settings.wide * zoom); height: root.h; x: railAt === "right" ? root.w - width : 0; zoom: 0.86; inset: root.pad; screen: S.Settings.output; topAt: S.Sides.of(S.Settings.screen, "top"); railAt: S.Sides.of(S.Settings.screen, "rail") } }
    }
    Component {
        id: windows
        Item {
            id: pair
            readonly property real gap: Math.max(4, Config.windows.between * 2)
            readonly property real tall: (root.h - 40 - gap) / 2
            Photo { anchors.fill: parent; shot: 1 }
            Repeater {
                model: ["terminal", "web"]
                Pane {
                    id: pane
                    required property string modelData
                    required property int index
                    x: root.pad + 6; y: 20 + index * (pair.tall + pair.gap); width: root.w - 2 * root.pad - 12; height: pair.tall; zoom: 1.6
                    edge: index ? Theme.steel : Theme.acid; color: Qt.alpha(Theme.ink, (index ? Config.windows.others : Config.windows.active) / 100)
                    Mock { anchors.fill: parent; kind: pane.modelData; zoom: 0.72; seed: 3 }
                }
            }
        }
    }
    Component { id: overview; Item { Model { view: Config.overview.view; height: Math.max(root.h, root.w * 9 / 16); width: height * 16 / 9; x: (root.w - width) / 2; y: (root.h - height) / 2 } } }
    // A desktop, halfway there.
    Component {
        id: motion
        Build {
            still: true; seed: 0.37; amount: Config.motion.enabled ? 0.6 : 1; cell: 9; from: Qt.vector2d(0, 1)
            Scene { width: root.h * 16 / 9; height: root.h; x: (root.w - width) / 2; picture: 2; zoom: 0.6; bars: false; windows: [["code", 0.1, 0.08, 0.8, 0.84]] }
        }
    }
    // The three fonts and what they are for.
    Component {
        id: type
        Rectangle {
            color: Theme.bone
            Column {
                anchors.centerIn: parent; width: root.w - 2 * root.pad - 40
                Title { color: Theme.ink; text: "R7g"; font.pixelSize: Math.min(root.h * 0.5, parent.width / 2) }
                Label { color: Theme.ink; font.pixelSize: 24; text: "0123456789 {}" }
                Label { role: "text"; color: Theme.ink; font.pixelSize: 24; text: "Rain until four, then clear" }
            }
        }
    }
    Component {
        id: notes
        Item {
            Photo { anchors.fill: parent; shot: 6 }
            Column {
                x: root.pad + 12; anchors { bottom: parent.bottom; bottomMargin: 0 } spacing: 12; opacity: S.Notifications.silenced ? 0.35 : 1
                scale: (root.w - 2 * root.pad - 24) / 420; transformOrigin: Item.BottomLeft; bottomPadding: 18
                Repeater { model: Config.notifications.popups; Note { required property int modelData; index: modelData } }
            }
        }
    }
    // The launcher with what you open most.
    Component {
        id: launcher
        Rectangle {
            id: menu
            color: Theme.ink
            readonly property var apps: S.Launcher.everyApp.slice(0, 7)
            readonly property real line: (root.h - 76) / 7
            Title { x: root.pad + 12; y: 22; font.pixelSize: 32; text: "Type to open"; color: Theme.mix(Theme.quiet, Theme.bone, 0.3); Rectangle { x: -10; width: 5; height: parent.height; color: Theme.acid } }
            Repeater {
                model: menu.apps
                Rectangle {
                    required property var modelData
                    required property int index
                    y: 76 + index * menu.line; width: root.w * 0.58; height: menu.line; color: index ? Theme.ink : Theme.acid
                    AppGlyph { x: root.pad + 12; anchors.verticalCenter: parent.verticalCenter; width: 20; height: 20; arrive: false; app: parent.modelData.app ?? parent.modelData.id ?? ""; color: parent.index ? Theme.bone : Theme.ink }
                    Title { x: root.pad + 44; width: parent.width - x - 8; elide: Text.ElideRight; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 17; text: parent.modelData.name ?? ""; color: parent.index ? Theme.bone : Theme.ink }
                }
            }
            Photo { x: root.w * 0.58; y: 76; width: root.w - x; height: root.h - 76; shot: 7; Rectangle { width: 4; height: parent.height; color: Theme.acid } }
        }
    }
    // The lock screen itself, as it is arranged now.
    Component { id: lock; Item { LockView { width: root.h * 16 / 9; x: S.Sides.of(S.Settings.screen, "rail") === "right" ? root.w - width - root.pad * 0.6 : root.pad * 0.6 } } }
    // What the page is about, at the level each is at.
    Component {
        id: levels
        Rectangle {
            color: Theme.ink
            Column {
                x: root.pad + 14; anchors.verticalCenter: parent.verticalCenter; width: root.w - 2 * root.pad - 28; spacing: 22
                Column {
                    width: parent.width; spacing: 10
                    Title { text: "Night light" }
                    Row { spacing: 3; Repeater { model: 24; Rectangle { required property int index; width: (root.w - 2 * root.pad - 28 - 69) / 24; height: 56; color: S.Settings.isNight(index * 60 + 30) ? Theme.accent : Theme.dim } } }
                }
                Repeater {
                    model: [["Battery", S.Power.level, Math.round(S.Power.level * 100) + "%"], ["Volume", S.Audio.percent / 100, S.Audio.percent + "%"], ["Brightness", S.Brightness.percent / 100, S.Brightness.percent + "%"]]
                    Column {
                        id: one
                        required property var modelData
                        width: root.w - 2 * root.pad - 28; spacing: 9
                        Item { width: parent.width; height: 20; Title { text: one.modelData[0] } Title { anchors.right: parent.right; text: one.modelData[2] } }
                        SegmentBar { width: parent.width; height: 24; count: 24; value: one.modelData[1] }
                    }
                }
            }
        }
    }
    Component { id: shortcuts; Rectangle { color: Theme.panel; Board { height: root.h - 60; width: height * 2.35; x: root.pad + 12; y: 30 } } }
    // The latest changes, and how many there are.
    Component {
        id: changes
        Rectangle {
            color: Theme.ink
            Title { id: sum; x: root.pad + 14; y: 14; font.pixelSize: 110; text: S.Settings.differing.length }
            Small { x: sum.x + sum.implicitWidth + 18; y: 66; lineHeight: 1.3; text: "of " + S.Settings.all.length + "\nchanged" }
            Column {
                y: 142; width: root.w
                Repeater {
                    model: S.Settings.differing.slice(0, 5)
                    Rectangle {
                        id: row
                        required property string modelData
                        required property int index
                        width: root.w; height: (root.h - 142) / 5; color: index ? index % 2 ? Theme.ink : Theme.panel : Theme.acid
                        Title { x: root.pad + 14; width: root.w * 0.5; elide: Text.ElideRight; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 16; text: S.Settings.entry(row.modelData).name; color: row.index ? Theme.bone : Theme.ink }
                        Title { anchors { right: parent.right; rightMargin: root.pad + 14; verticalCenter: parent.verticalCenter } width: Math.min(implicitWidth, root.w * 0.24); elide: Text.ElideRight; font.pixelSize: 16; text: S.Settings.shown(row.modelData, Config.value(row.modelData)); color: row.index ? Theme.accent : Theme.ink }
                    }
                }
            }
        }
    }
}
