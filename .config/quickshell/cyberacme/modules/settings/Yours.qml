import QtQuick
import Quickshell
import qs.theme
import qs.config
import qs.components
import qs.modules.bar
import qs.modules.widgets
import qs.services as S

// Widgets you make: a command, how often it runs, and how what it prints looks.
Item {
    id: root
    property string picked: S.Own.names[0] ?? ""
    readonly property var names: S.Own.names
    onNamesChanged: if (!names.includes(picked)) picked = names[names.length - 1] ?? ""
    readonly property var said: S.Own.of(picked)
    readonly property bool there: picked !== ""
    readonly property string place: there ? S.Bars.place(picked) : ""
    signal wanted(string name)
    Flickable {
        width: 332; height: Math.min(contentHeight, 620); contentHeight: list.height; clip: true; boundsBehavior: Flickable.StopAtBounds
        Column {
            id: list
            width: 330; spacing: 6
            Repeater {
                model: ScriptModel { values: root.names }
                Press {
                    id: one
                    required property string modelData
                    width: 330; height: 62; bare: true; selected: modelData === root.picked; onPressed: root.picked = modelData
                    Glyph { x: 18; anchors.verticalCenter: parent.verticalCenter; width: 20; height: 20; name: S.Widgets.get(one.modelData, "icon"); color: one.front }
                    Label { x: 52; y: 11; width: 260; role: "display"; font.pixelSize: 16; text: S.Widgets.title(one.modelData); color: one.front }
                    Label { x: 52; y: 35; width: 260; font.pixelSize: 12; color: one.soft; text: S.Widgets.get(one.modelData, "command") === "" ? "No command yet" : S.Own.of(one.modelData).at === 0 ? "Has not run" : S.Own.failed(one.modelData) ? "Went wrong" : "Shows " + S.Own.shown(one.modelData) }
                }
            }
        }
    }
    Column {
        y: Math.min(list.height, 620) + (root.names.length > 0 ? 6 : 0); width: 330; spacing: 18
        Press { width: 330; height: 50; icon: "add"; text: root.names.length > 0 ? "Make another" : "Make one"; onPressed: { const n = S.Own.make(); if (n) root.picked = n; } }
        Small { width: 330; wrapMode: Text.WordWrap; lineHeight: 1.45; text: "Whatever your command prints goes on the bar. Print two lines, and the second one shows when you point at it." }
    }
    Rectangle {
        x: 360; width: root.width - x; height: 800; color: Theme.ink; visible: root.there
        Title { x: 34; y: 24; width: 560; elide: Text.ElideRight; font.pixelSize: 32; color: Theme.acid; text: root.there ? S.Widgets.title(root.picked) : "" }
        Row {
            anchors { right: parent.right; rightMargin: 28 } y: 22; spacing: 6
            Repeater {
                model: root.place === "" ? ["top", "rail"] : []
                Press { required property string modelData; height: 42; text: modelData === "top" ? "Add to the horizontal bar" : "To the vertical"; onPressed: { const at = S.Bars.list(modelData).findIndex(n => S.Bars.fills(n)); S.Bars.move(root.picked, "", modelData, at < 0 ? undefined : at + 1); } }
            }
            Press { visible: root.place !== ""; height: 42; text: "Take off the bar"; onPressed: S.Bars.move(root.picked, root.place, "", 0) }
            Press { height: 42; width: 92; text: root.said.running ? "Runs" : "Test"; enabled: !root.said.running && (S.Widgets.get(root.picked, "command") !== "" || (Window.activeFocusItem?.saves === "command" && Window.activeFocusItem.text !== "")); base: Theme.bone; onPressed: S.Own.run(root.picked) }
            Press { height: 42; width: 92; text: "Delete"; danger: true; onPressed: S.Own.remove(root.picked) }
        }
        Loader {
            active: root.there
            sourceComponent: Item {
                Column {
                    x: 34; y: 84; width: 560; spacing: 12
                    Group { widget: root.picked; title: "What it shows"; part: "make" }
                    Group { widget: root.picked; title: "When"; part: "when" }
                }
                Column {
                    x: 650; y: 84; width: 416; spacing: 12
                    Title { height: 30; verticalAlignment: Text.AlignVCenter; text: "How it looks" }
                    Tiles { widget: root.picked; width: parent.width; tall: false; screen: S.Settings.output }
                    Row {
                        spacing: 16
                        Rectangle { width: 48; height: Math.min(150, Math.max(70, side.long + 16)); color: Theme.panel; clip: true; Preview { id: side; anchors.centerIn: parent; name: root.picked; tall: true; screen: S.Settings.output } }
                        Small { anchors.verticalCenter: parent.verticalCenter; text: "On the vertical bar" }
                    }
                    Group { widget: root.picked; title: "Clicks"; part: "click" }
                    Title { height: 30; verticalAlignment: Text.AlignVCenter; text: "Last time it ran" }
                    Rectangle {
                        width: parent.width; height: 92; color: Theme.panel
                        Label { x: 16; y: 12; width: parent.width - 32; font.pixelSize: 14; text: root.said.at === 0 ? "Not yet. Test runs it once" : root.said.text || (S.Own.failed(root.picked) ? "Nothing printed" : "Nothing printed, so it hides") }
                        Label { visible: root.said.at > 0; x: 16; y: 36; width: parent.width - 32; font.pixelSize: 12; color: Theme.quiet; text: root.said.more || Qt.formatTime(new Date(root.said.at), "HH:mm:ss") + ", took " + (root.said.took / 1000).toFixed(1) + " s" }
                        Label { visible: root.said.at > 0; x: 16; y: 60; width: parent.width - 32; font.pixelSize: 12; color: S.Own.failed(root.picked) ? Theme.signal : Theme.acid; text: !S.Own.failed(root.picked) ? "Ended well" : root.said.code === 124 ? "Stopped after a minute" : root.said.wrong || "Ended with error " + root.said.code }
                    }
                }
            }
        }
    }
}
