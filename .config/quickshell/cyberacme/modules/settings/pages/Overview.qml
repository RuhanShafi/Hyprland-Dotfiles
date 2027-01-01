import QtQuick
import qs.theme
import qs.config
import qs.components
import qs.modules.settings
import qs.services as S

// Three kinds of overview side by side. The one in use keeps moving, and so does the one you point at.
Item {
    id: root
    Component.onCompleted: S.Settings.aim = ""
    Row {
        spacing: 14
        Repeater {
            model: [["stack", "Stack", "Workspaces in a pile, with a list beside it"], ["workspaces", "Flip 3D, workspaces", "One card for each workspace"], ["windows", "Flip 3D, windows", "One card for each window, last used first"]]
            Press {
                id: kind
                required property var modelData
                bare: true; width: 477; height: 376; selected: Config.overview.view === modelData[0]
                onPressed: S.Settings.set("overview.view", modelData[0])
                Model { x: 8; y: 8; width: 461; height: 260; view: kind.modelData[0]; playing: kind.selected || kind.hovered }
                Title { x: 20; y: 290; font.pixelSize: 28; text: kind.modelData[1]; color: kind.front }
                Small { x: 20; y: 334; text: kind.modelData[2]; color: kind.soft }
            }
        }
    }
    Column {
        y: 410; width: 700
        Option { path: "overview.empty"; enabled: Config.overview.view !== "windows"; opacity: enabled ? 1 : 0.4; note: enabled ? entry.note : "Only for views of workspaces" }
        Option { path: "overview.effects" }
        Option { path: "overview.release" }
        Line {
            name: "See it now"; note: "Opens it over this page"
            Press { anchors { right: parent.right; verticalCenter: parent.verticalCenter } height: 40; text: "Open overview"; base: Theme.bone; onPressed: { S.Settings.close(); S.Overview.show(); } }
        }
    }
    Column {
        x: 768; y: 410; width: 692
        Repeater {
            model: [["Super + Tab", Config.overview.release ? "Hold Super and tap Tab, then let go to go there" : "Open it, and then the next one"], ["Arrows or wheel", "Forwards and back"], ["Type", "Find a window by app or title"], [Config.overview.release ? "Let go, or click" : "Enter or click", "Go there"], ["1 to 0", "Go to that workspace. With Shift, send the window"], ["Delete or middle click", Config.overview.view === "workspaces" ? "Not in this view" : "Close the window"]].filter(k => S.Overview.finds || k[0] !== "Type")
            Line { id: how; required property var modelData; height: 56; Small { y: 18; font { pixelSize: 15; bold: true } color: Theme.bone; text: how.modelData[0] } Small { x: 250; y: 18; width: how.width - 250; elide: Text.ElideRight; font.pixelSize: 15; text: how.modelData[1] } }
        }
    }
}
