import QtQuick
import qs.theme
import qs.config
import qs.components
import qs.modules.settings
import qs.services as S

Item {
    Shot { width: 720; height: 405; source: Theme.wallpaper; detail: Qt.size(1440, 810) }
    Block { y: 339; width: 300; height: 66; topRight: 20; Title { x: 20; y: 12; font.pixelSize: 22; text: "Your wallpaper" } Small { x: 20; y: 40; font.pixelSize: 13; text: "Chosen in skwd" } }
    Press { x: 564; y: 349; width: 140; height: 40; text: "Open skwd"; base: Theme.bone; onPressed: { S.Settings.close(); S.Settings.start(["skwd-wall-v2"]); } }
    Column {
        x: 768; width: 692
        Option { path: "colours.followWallpaper" }
        Option { path: "colours.terminal" }
        Option { path: "colours.panels" }
        Option { path: "colours.contrast"; room: 120 }
        Line { name: "The accent now"; note: "On black"; Title { anchors { right: parent.right; verticalCenter: parent.verticalCenter } font.pixelSize: 22; text: Theme.contrast(Theme.accent, Theme.ink).toFixed(1) + " to 1" } }
    }
    Row {
        y: 440
        Repeater {
            model: [["Accent", Theme.accent, "Icons, bars, frames", 1], ["Music", Theme.music, "Player", 1], ["Quiet", Theme.quiet, "Small text", 1], ["Tile", Theme.tile, "Buttons", 1], ["Panel", Theme.panel, "Backgrounds", 1], ["Focus", Theme.acid, "Chosen, on", 0], ["Bone", Theme.bone, "Main text", 0], ["Ink", Theme.ink, "Base", 0], ["Alarm", Theme.signal, "Danger only", 0]]
            Rectangle {
                id: slab
                required property var modelData
                required property int index
                readonly property color front: Theme.on(modelData[1])
                width: index === 0 ? 276 : 148; height: 496 - (modelData[3] ? 0 : 60); color: modelData[1]; border { width: index === 7 ? 1 : 0; color: Theme.line }
                Title { width: slab.height - 110; height: slab.index === 0 ? 150 : 92; rotation: -90; x: 14 + height / 2 - width / 2; y: 24 + width / 2 - height / 2; verticalAlignment: Text.AlignVCenter; font.pixelSize: slab.index === 0 ? 100 : 70; text: slab.modelData[0]; color: slab.front }
                Small { x: 16; y: parent.height - 56; font { bold: true; pixelSize: 15 } text: "#" + String(slab.modelData[1]).slice(-6).toUpperCase(); color: slab.front }
                Small { x: 16; y: parent.height - 32; font.pixelSize: 13; text: slab.modelData[2]; color: slab.front }
            }
        }
    }
    Small { x: 868; y: 900; text: "These four stay the same with every wallpaper" }
}
