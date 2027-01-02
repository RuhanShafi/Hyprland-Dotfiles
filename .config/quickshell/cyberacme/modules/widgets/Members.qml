import QtQuick
import Quickshell
import qs.theme
import qs.config
import qs.components
import qs.services

// What is in a group: click one for its place in the group, its own settings, or to take it out. The plus adds more.
Column {
    id: root
    property string group
    readonly property var names: Bars.members(group)
    readonly property var others: Bars.widgets.filter(n => Bars.joins(n) && !names.includes(n) && !(n === "battery" && !Power.present))
    property string picked: ""
    property bool adding: names.length === 0
    onGroupChanged: { picked = ""; adding = Bars.members(group).length === 0; }
    onNamesChanged: if (!names.includes(picked)) picked = ""
    signal wanted(string name)         // its own settings were asked for
    width: parent?.width ?? 0; spacing: 8
    Label { height: 24; verticalAlignment: Text.AlignVCenter; role: "display"; font.pixelSize: 19; text: "In it" }
    Flow {
        width: parent.width; spacing: 6
        Repeater {
            model: ScriptModel { values: root.names }
            Press { required property string modelData; width: 50; height: 44; icon: Widgets.about(modelData)?.icon ?? "close"; selected: root.picked === modelData; onPressed: { root.picked = root.picked === modelData ? "" : modelData; root.adding = false; } }
        }
        Press { width: 50; height: 44; icon: root.adding ? "close" : "add"; visible: root.others.length > 0; onPressed: { root.adding = !root.adding; root.picked = ""; } }
    }
    Row {
        visible: root.picked !== ""; spacing: 6
        readonly property int at: root.names.indexOf(root.picked)
        id: about
        Press { width: 40; icon: "chevron-left"; enabled: about.at > 0; onPressed: Bars.shift(root.picked, root.group, -1) }
        Press { width: 40; icon: "chevron-right"; enabled: about.at < root.names.length - 1; onPressed: Bars.shift(root.picked, root.group, 1) }
        Press { text: "Take out"; onPressed: Bars.out(root.picked, root.group) }
        Press { text: Widgets.title(root.picked) + " settings"; onPressed: root.wanted(root.picked) }
    }
    Label { visible: root.adding; font.pixelSize: 12; color: Theme.mix(Theme.quiet, Theme.bone, 0.3); text: "Add one. It moves here from where it is" }
    Flow {
        visible: root.adding; width: parent.width; spacing: 6
        Repeater { model: root.adding ? root.others : []; Press { required property string modelData; size: 13; icon: Widgets.about(modelData)?.icon ?? "close"; text: Widgets.title(modelData); onPressed: Bars.move(modelData, Bars.place(modelData), root.group) } }
    }
}
