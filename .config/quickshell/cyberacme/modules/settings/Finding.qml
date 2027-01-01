import QtQuick
import qs.theme
import qs.config
import qs.components
import qs.services as S

// Settings that match what you type. The chosen one can be changed right there.
Item {
    id: root
    readonly property var hits: S.Settings.hits
    readonly property int most: 7
    readonly property int first: Math.max(0, Math.min(S.Settings.hit - 3, hits.length - most))
    readonly property string best: hits[S.Settings.hit]?.name ?? ""
    Prompt { id: prompt; color: "transparent"; typed: S.Settings.find; room: 1300; rest: root.best.toLowerCase().startsWith(typed.toLowerCase()) ? root.best.slice(typed.length) : "" }
    Small {
        anchors { right: parent.right; rightMargin: 24 } y: 46; font.pixelSize: 16
        text: root.hits.length === 0 ? "Nothing by that name. Backspace to try again" : root.hits.length + (root.hits.length === 1 ? " setting" : " settings") + (S.Settings.item?.kind === "slide" ? ". Left and right change it" : ". Tab to choose, Enter to do it")
    }
    Column {
        id: list
        x: 48; y: 150; width: 1776
        Repeater {
            model: root.hits.slice(root.first, root.first + root.most)
            Rectangle {
                id: row
                required property var modelData
                required property int index
                readonly property int place: root.first + index
                readonly property bool on: place === S.Settings.hit
                readonly property color front: on ? Theme.ink : Theme.bone
                width: 1776; height: on ? 176 : 108; color: on ? Theme.acid : place % 2 ? Theme.mix(Theme.panel, Theme.ink, 0.35) : Theme.ink
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (row.on) S.Settings.show(row.modelData.page); else { S.Settings.act = 0; S.Settings.hit = row.place; } }
                Title { x: 36; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 24; text: S.Settings.pages[row.modelData.page].name; color: row.on ? Theme.ink : Theme.mix(Theme.dim, Theme.bone, 0.3) }
                Title { id: name; x: 270; y: row.on ? (row.modelData.note ? 40 : 58) : row.modelData.note ? 26 : 40; font.pixelSize: row.on ? 48 : 27; text: row.modelData.name; color: row.front }
                Small { x: 272; y: row.on ? 114 : 66; font.pixelSize: row.on ? 17 : 14; text: row.modelData.note; color: row.on ? Theme.ink : Theme.mix(Theme.quiet, Theme.bone, 0.45) }
                Title { visible: !row.on && row.modelData.path !== ""; anchors { right: parent.right; rightMargin: 36; verticalCenter: parent.verticalCenter } font.pixelSize: 26; text: !visible ? "" : S.Settings.shown(row.modelData.path, Config.value(row.modelData.path)) }
                Loader {
                    active: row.on
                    anchors { right: parent.right; rightMargin: 36; verticalCenter: parent.verticalCenter }
                    sourceComponent: Row {
                        spacing: 24
                        Level { visible: row.modelData.kind === "slide"; path: visible ? row.modelData.path : "motion.cell"; width: 420; room: 110; size: 30; color: Theme.ink; empty: Theme.mix(Theme.acid, Theme.ink, 0.25); anchors.verticalCenter: parent.verticalCenter }
                        Title { visible: row.modelData.kind === "own"; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 30; color: Theme.ink; text: !visible ? "" : S.Settings.shown(row.modelData.path, Config.value(row.modelData.path)) }
                        Actions { width: Math.min(720, { flip: 270, pick: 720, page: 440 }[row.modelData.kind] ?? 170); list: S.Settings.acts.map(a => a.text); chosen: S.Settings.act; onChoose: i => S.Settings.act = i; onRun: i => S.Settings.acts[i]?.run() }
                    }
                }
            }
        }
    }
    Row {
        x: 48; y: list.y + list.height + 28; spacing: 12; visible: height > 120
        height: Math.min(340, root.height - y - 16); clip: true
        Shot { width: 584; height: 340; source: S.Settings.shot(7, true) }
        Shot { width: 584; height: 340; source: S.Settings.shot(8, true); jolt: 0.5 }
        Shot { width: 584; height: 340; source: S.Settings.shot(9, true) }
    }
}
