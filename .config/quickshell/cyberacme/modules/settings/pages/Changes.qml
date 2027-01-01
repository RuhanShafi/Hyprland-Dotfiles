import QtQuick
import qs.theme
import qs.config
import qs.components
import qs.modules.settings
import qs.services as S

Item {
    id: root
    readonly property var list: S.Settings.differing
    readonly property int total: S.Settings.all.length
    property int over: 0
    Title { id: number; y: -34; font.pixelSize: 330; text: root.list.length }
    Item {
        x: number.implicitWidth + 40; width: 1460 - x
        Small { y: 58; font.pixelSize: 17; color: Theme.bone; lineHeight: 1.5; text: "of " + root.total + " settings differ from the defaults." + (root.list.length > 0 && S.Settings.ago(root.list[0]) ? "\nLast change: " + S.Settings.ago(root.list[0]).toLowerCase() + "." : root.list.length > 0 ? "" : "\nNothing to put back.") }
        Row { y: 152; spacing: 4; Repeater { model: S.Settings.all; Rectangle { required property var modelData; width: (parent.parent.width - (root.total - 1) * 4) / root.total; height: 100; color: root.list.includes(modelData.path) ? Theme.acid : Theme.dim } } }
    }
    ListView {
        y: 330; width: 1460; height: 340; clip: true; boundsBehavior: Flickable.StopAtBounds
        model: root.list
        delegate: Item {
            id: row
            required property string modelData
            required property int index
            readonly property var entry: S.Settings.entry(modelData)
            readonly property bool on: index === Math.min(root.over, root.list.length - 1)
            readonly property color front: on ? Theme.ink : Theme.bone
            width: 1460; height: on ? 124 : 80
            HoverHandler { onHoveredChanged: if (hovered) root.over = row.index }
            Rectangle { anchors.fill: parent; color: row.on ? Theme.acid : row.index % 2 ? Theme.mix(Theme.panel, Theme.ink, 0.35) : Theme.ink }
            Title { x: 28; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 24; text: S.Settings.pages[row.entry.page]?.name ?? "File"; color: row.on ? Theme.ink : Theme.mix(Theme.dim, Theme.bone, 0.3) }
            Title { x: 250; width: 430; elide: Text.ElideRight; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: row.on ? 32 : 25; text: row.entry.name; color: row.front }
            Title { x: 700; width: 170; elide: Text.ElideRight; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 25; text: S.Settings.shown(row.modelData, Config.initial(row.modelData)); color: row.on ? Theme.mix(Theme.ink, Theme.acid, 0.4) : Theme.mix(Theme.dim, Theme.bone, 0.3); font.strikeout: true }
            Title { x: 885; width: 230; elide: Text.ElideRight; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: row.on ? 40 : 30; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 18; text: S.Settings.shown(row.modelData, Config.value(row.modelData)); color: row.front }
            Small { x: 1130; anchors.verticalCenter: parent.verticalCenter; text: S.Settings.ago(row.modelData); color: row.on ? Theme.ink : Theme.mix(Theme.quiet, Theme.bone, 0.45) }
            Press { anchors { right: parent.right; rightMargin: 24; verticalCenter: parent.verticalCenter } height: 44; text: "Put back"; base: row.on ? Theme.ink : Theme.tile; onPressed: S.Settings.reset(row.modelData) }
        }
    }
    component Row2: Line { id: row; property string button; property bool strong: false; signal pressed(); Press { visible: row.button !== ""; anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: row.button; base: row.strong ? Theme.bone : Theme.tile; onPressed: row.pressed() } }
    Column {
        y: 700; width: 690
        Row2 { name: "Settings file"; note: "~/.local/state/cyberacme/settings.json"; button: "Open"; onPressed: { S.Settings.close(); S.Settings.start(["xdg-open", Config.folder + "/settings.json"]); } }
        Row2 { name: "Save a copy"; note: "To keep, or to move to another computer"; button: "Save copy"; strong: true; onPressed: S.Settings.ask("save") }
        Row2 { name: "Use a saved copy"; note: "Undo brings these back"; button: "Choose file"; onPressed: S.Settings.ask("use") }
    }
    Column {
        x: 770; y: 700; width: 690
        Row2 { name: "Shell"; note: S.Settings.versions; button: "Restart shell"; onPressed: S.Settings.restart() }
        Line { name: "Backup parts"; note: "Waybar, Rofi, hyprlock, swaync, wlogout"; Title { anchors { right: parent.right; verticalCenter: parent.verticalCenter } font.pixelSize: 20; text: S.Settings.spares.length === 0 ? "All installed" : "Missing " + S.Settings.spares.join(", "); color: S.Settings.spares.length === 0 ? Theme.acid : Theme.signal } }
        Line { name: "Your own graphics"; note: "Files in theme/graphics replace the built-in ones"; Title { anchors { right: parent.right; verticalCenter: parent.verticalCenter } font.pixelSize: 22; text: S.Settings.graphics } }
    }
}
