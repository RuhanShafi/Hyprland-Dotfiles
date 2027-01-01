import QtQuick
import Quickshell
import qs.theme
import qs.config
import qs.components
import qs.modules.notifications
import qs.services as S

// What is waiting, what came earlier, silence, keeping the screen on, and the rules for each app.
Item {
    id: root
    readonly property var all: S.Notifications
    property bool ruling: false        // showing the rules
    property string expanded: ""
    readonly property bool empty: all.list.length === 0
    readonly property int room: 548    // most height for the list
    implicitHeight: 246 + list.height + 12 + 48
    // Opening it takes the pop-ups away. Everything counts as seen once it closes.
    Component.onCompleted: all.hidePopups()
    Component.onDestruction: { all.markSeen(); all.answering = null; }

    // Earlier ones, one row for each app.
    readonly property var groups: {
        const found = {}, out = [];
        for (const e of all.earlier) { if (!found[e.app]) out.push(found[e.app] = { app: e.app, name: e.name, items: [] }); found[e.app].items.push(e); }
        return out;
    }

    Label { x: 24; y: 20; width: 380; role: "display"; font.pixelSize: 40; minimumPixelSize: 24; fontSizeMode: Text.HorizontalFit; text: root.ruling ? "Rules" : root.all.count > 0 ? root.all.count + " waiting" : "Nothing new" }
    Press { anchors { right: parent.right; rightMargin: 24 } y: 28; width: 112; height: 36; focus: true; visible: root.ruling || !root.empty; text: root.ruling ? "Back" : "Clear all"; onPressed: if (root.ruling) root.ruling = false; else root.all.clear() }

    Rectangle {
        y: 86; width: root.width - 3; height: 100; color: Theme.panel
        Glyph { x: 24; y: 14; width: 24; height: 24; name: root.all.silenced ? "bell-off" : "bell" }
        Label { x: 60; y: 16; role: "display"; font.pixelSize: 18; text: "Silence" }
        Label { anchors { right: parent.right; rightMargin: 21 } y: 18; visible: root.all.silenced; font.pixelSize: 14; text: "Urgent ones still pop up"; color: Theme.quiet }
        Row {
            id: quiet
            x: 24; y: 50; spacing: 6
            readonly property string clock: Qt.formatTime(new Date(root.all.until), "HH:mm")
            readonly property bool morning: root.all.until > 0 && root.all.until % 60000 === 0
            readonly property var chosen: [root.all.until === 0, root.all.until > 0 && !morning, morning, root.all.until < 0]
            Repeater {
                model: ["Off", quiet.chosen[1] ? "Until " + quiet.clock : "1 hour", "Until " + Config.notifications.morning, "Always"]
                Press {
                    required property string modelData
                    required property int index
                    width: (root.width - 51 - 18) / 4; height: 36; text: modelData; selected: quiet.chosen[index]
                    onPressed: root.all.silence([0, Date.now() + 3600000 + 1, root.all.morning(), -1][index])
                }
            }
        }
    }

    Rectangle {
        y: 190; width: root.width - 3; height: 48; color: Theme.panel
        Glyph { x: 24; y: 12; width: 24; height: 24; name: "awake"; color: S.Awake.on ? Theme.acid : Theme.bone }
        Label { x: 60; y: 14; role: "display"; font.pixelSize: 18; text: "Keep awake" }
        Label { anchors { right: awake.left; rightMargin: 14 } y: 16; font.pixelSize: 14; text: S.Awake.on ? "Screen stays on" : "Screen turns off as usual"; color: Theme.quiet }
        Switch { id: awake; anchors { right: parent.right; rightMargin: 21 } y: 11; on: S.Awake.on; onToggled: S.Awake.toggle() }
    }

    component Head: Item {
        property string text
        property string hint
        width: parent.width; height: 36
        Label { y: 9; role: "display"; font.pixelSize: 17; text: parent.text }
        Label { anchors.right: parent.right; y: 11; font.pixelSize: 14; text: parent.hint; color: Theme.quiet }
    }

    Flickable {
        id: list
        x: 24; y: 246; width: root.width - 48
        height: Math.min(root.room, contentHeight); contentHeight: root.ruling ? rules.height : waiting.height
        clip: true; interactive: contentHeight > height; boundsBehavior: Flickable.StopAtBounds

        Column {
            id: waiting
            width: list.width; spacing: 6; visible: !root.ruling
            Label { visible: root.empty; width: parent.width; height: 60; verticalAlignment: Text.AlignVCenter; text: "New notifications wait here"; color: Theme.quiet }
            Head { visible: root.all.count > 0; text: "New"; hint: "Swipe right to remove" }
            Repeater {
                model: ScriptModel { values: root.all.fresh }
                Build {
                    id: slot
                    required property var modelData
                    width: list.width; height: card.implicitHeight
                    Card { id: card; width: parent.width; entry: slot.modelData; light: true }
                }
            }
            Head { visible: root.groups.length > 0; text: "Earlier"; hint: "Click to read" }
            Repeater {
                model: root.groups.length
                Column {
                    id: group
                    required property int index
                    readonly property var about: root.groups[index] ?? { app: "", name: "", items: [] }
                    readonly property var first: about.items[0] ?? null
                    readonly property bool open: root.expanded === about.app
                    width: list.width; spacing: 6
                    Press {
                        id: row
                        // A single one opens into its card. Several keep this row above them.
                        visible: !group.open || group.about.items.length > 1
                        width: parent.width; height: 62; bare: true
                        onPressed: root.expanded = group.open ? "" : group.about.app
                        AppGlyph { x: 18; y: 19; width: 24; height: 24; visible: group.about.app !== "system"; app: group.about.app; color: row.front }
                        Glyph { x: 18; y: 19; width: 24; height: 24; visible: group.about.app === "system"; name: "bell"; color: row.front }
                        Label { x: 58; y: 11; width: 300; role: "display"; font.pixelSize: 16; text: group.about.name; color: row.front }
                        Label { x: 58; y: 35; width: row.width - 58 - 70; font.pixelSize: 14; text: group.first ? (group.first.title || group.first.body).replace(/\n/g, " ") : ""; color: row.soft }
                        Label { anchors { right: parent.right; rightMargin: 14 } y: 12; visible: !over.hovered; font.pixelSize: 14; text: group.first ? Qt.formatTime(new Date(group.first.time), "HH:mm") : ""; color: row.soft }
                        Rectangle {
                            visible: group.about.items.length > 1 && !over.hovered
                            anchors { right: parent.right; rightMargin: 14 } y: 34; width: more.width + 14; height: 20; color: Theme.dim
                            Label { id: more; anchors.centerIn: parent; font { bold: true; pixelSize: 13 } text: "+" + (group.about.items.length - 1) }
                        }
                        // Removes everything from this app.
                        HoverHandler { id: over }
                        Press { anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } width: 34; height: 34; visible: over.hovered; icon: "close"; base: Theme.ink; onPressed: [...group.about.items].forEach(e => root.all.dismiss(e)) }
                    }
                    Repeater {
                        model: ScriptModel { values: group.open ? group.about.items : [] }
                        Build {
                            id: old
                            required property var modelData
                            width: list.width; height: oldCard.implicitHeight
                            Card { id: oldCard; width: parent.width; entry: old.modelData }
                        }
                    }
                }
            }
        }

        Column {
            id: rules
            width: list.width; spacing: 6; visible: root.ruling
            Head { text: "Apps"; hint: "Urgent ones pop up unless off" }
            Label { visible: root.all.apps.length === 0; width: parent.width; height: 50; verticalAlignment: Text.AlignVCenter; text: "Apps appear here once they send something"; color: Theme.quiet }
            Repeater {
                model: root.ruling ? root.all.apps.length : 0
                Rectangle {
                    id: line
                    required property int index
                    readonly property var about: root.all.apps[index] ?? { app: "", name: "" }
                    width: list.width; height: 52; color: Theme.tile
                    AppGlyph { x: 16; y: 15; width: 22; height: 22; visible: line.about.app !== "system"; app: line.about.app }
                    Glyph { x: 16; y: 15; width: 22; height: 22; visible: line.about.app === "system"; name: "bell" }
                    Label { x: 52; y: 17; width: line.width - 52 - 290; role: "display"; font.pixelSize: 15; text: line.about.name }
                    Row {
                        anchors { right: parent.right; rightMargin: 8 } y: 9; spacing: 4
                        Repeater {
                            model: [["popup", "Pop up"], ["list", "List only"], ["off", "Off"]]
                            Press { required property var modelData; width: modelData[0] === "off" ? 60 : 100; height: 34; base: Theme.ink; text: modelData[1]; selected: root.all.rule(line.about.app) === modelData[0]; onPressed: root.all.setRule(line.about.app, modelData[0]) }
                        }
                    }
                }
            }
        }
    }
    Footer { y: list.y + list.height + 9; width: (root.width - 3) / 2; height: 48; inset: 24; visible: !root.ruling; text: "Rules for each app"; onPressed: root.ruling = true }
    Footer { x: (root.width - 3) / 2; y: list.y + list.height + 9; width: (root.width - 3) / 2; height: 48; inset: 24; visible: !root.ruling; text: "Power options"; onPressed: S.Session.show() }
}
