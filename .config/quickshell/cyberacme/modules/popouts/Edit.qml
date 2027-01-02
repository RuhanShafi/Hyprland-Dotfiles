import QtQuick
import Quickshell
import qs.theme
import qs.config
import qs.components
import qs.services as S
import qs.modules.widgets

// The editor for one widget, under the widget itself. The Bars page in the settings has the same controls.
Item {
    id: root
    readonly property color line: Theme.acid
    readonly property string name: S.Widgets.editing
    readonly property bool folded: S.Widgets.get(S.Bars.place(name), "style") === "folded"
    readonly property string submenu: S.Popouts.items.find(i => i.moduleId === name)?.popout ?? ""
    readonly property var tabs: {
        const has = part => S.Widgets.list(name, part).length > 0, out = [];
        if (S.Widgets.about(name)?.looks || has("")) out.push("Look");
        if (has("when") || has("line") || has("warn")) out.push("When");
        if (has("click")) out.push("Clicks");
        if (has("make")) out.push("Runs");
        return out;
    }
    property string wanted: "Look"
    readonly property string tab: tabs.includes(wanted) ? wanted : tabs[0] ?? ""
    implicitHeight: body.y + body.height + 78

    Label { x: 26; y: 18; role: "display"; font.pixelSize: 30; text: S.Widgets.title(root.name) }
    Row {
        anchors { right: parent.right; rightMargin: 26 } y: 22; spacing: 4; visible: root.tabs.length > 1
        Repeater { model: root.tabs; Press { required property string modelData; height: 34; size: 13; text: modelData; selected: modelData === root.tab; onPressed: root.wanted = modelData } }
    }
    Column {
        id: body
        x: 32; y: 74; width: parent.width - 58; spacing: 14
        Members { visible: Registry.kind(root.name) === "group"; group: visible ? root.name : ""; onWanted: name => S.Widgets.editNamed(name) }
        Tiles { visible: root.tab === "Look" && looks.length > 0; widget: root.name; width: parent.width; tall: S.Widgets.bar === "rail" && !root.folded; screen: Quickshell.screens.find(s => s.name === S.Popouts.screen) ?? null }
        Group { visible: root.tab === "Look" && keys.length > 0; widget: root.name }
        Group { visible: root.tab === "When" && keys.length > 0; widget: root.name; part: "when" }
        Lines { visible: root.tab === "When" && warn !== null; widget: root.name }
        Group { visible: root.tab === "When" && keys.length > 0; widget: root.name; part: "warn" }
        Group { visible: root.tab === "Runs"; widget: root.name; part: "make" }
        Group { visible: root.tab === "Clicks" && keys.length > 0; widget: root.name; part: "click" }
    }
    Row {
        x: 32; anchors { bottom: parent.bottom; bottomMargin: 20 } spacing: 6
        Press { height: 38; width: 88; text: "Done"; base: Theme.bone; onPressed: S.Popouts.close() }
        Press { height: 38; width: 88; text: "Undo"; enabled: Config.past.length > S.Widgets.from; onPressed: Config.undo() }
        Press { height: 38; text: "All settings"; onPressed: { S.Settings.aim = "widgets." + root.name; S.Settings.show(1); } }
        Press { visible: S.Bars.made(root.name); height: 38; text: "Remove"; danger: true; onPressed: { const name = root.name; S.Popouts.close(); S.Bars.move(name, S.Bars.place(name), "", 0); } }
        Press { visible: root.submenu in S.Menus.all; height: 38; text: "Its submenu"; onPressed: S.Menus.edit(root.submenu) }
    }
    Label { visible: !(root.submenu in S.Menus.all) && !S.Bars.made(root.name); anchors { right: parent.right; rightMargin: 26; bottom: parent.bottom; bottomMargin: 32 } font.pixelSize: 12; color: Theme.quiet; text: "Changes show at once" }
}
