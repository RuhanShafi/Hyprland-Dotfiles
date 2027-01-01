import QtQuick
import qs.theme
import qs.components
import qs.modules.settings
import qs.services as S

// The way to the shortcuts page. There is nothing to set here: the shortcuts are in the Hyprland config.
Item {
    id: root
    Component.onCompleted: { S.Settings.aim = ""; S.Shortcuts.read(); }
    Press {
        id: keys
        bare: true; width: 1460; height: 540; base: Theme.panel; color: base
        onPressed: S.Shortcuts.show()
        Board { x: 16; y: 16; width: parent.width - 32; height: parent.height - 32 }
        Rectangle { anchors.fill: parent; visible: keys.hovered; color: "transparent"; border { width: 3; color: Theme.acid } }
    }
    Column {
        y: 576; width: 700
        Line {
            name: S.Shortcuts.all.length + " shortcuts"; note: "Each green square is one"
            Press { anchors { right: parent.right; verticalCenter: parent.verticalCenter } height: 40; text: "Open shortcuts"; base: Theme.bone; onPressed: S.Shortcuts.show() }
        }
        Line { name: "To change one"; note: "Edit ~/.config/hypr/hyprland/keybinds.lua. Both pages follow" }
    }
    Column {
        x: 768; y: 576; width: 692
        Repeater {
            model: [["Super + /", "Open it from anywhere"], ["Hold Super, Shift, Ctrl, Alt", "Pick out the keys that go with it"], ["Type", "Find a shortcut by what it does"], ["Esc", "Close it"]]
            Line { id: how; required property var modelData; height: 56; Small { y: 18; font { pixelSize: 15; bold: true } color: Theme.bone; text: how.modelData[0] } Small { x: 290; y: 18; width: how.width - 290; elide: Text.ElideRight; font.pixelSize: 15; text: how.modelData[1] } }
        }
    }
}
