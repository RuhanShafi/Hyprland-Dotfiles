import QtQuick
import Quickshell
import qs.theme
import qs.config
import qs.components
import qs.services as S

// Every submenu, to arrange without opening it. These are the real ones, smaller when they have to be.
Item {
    id: root
    property string menu: "calendar"
    readonly property var names: Object.keys(S.Menus.all).filter(n => n !== "battery" || S.Power.present)
    Column {
        y: 12; width: 216; spacing: 6
        Repeater {
            model: root.names
            Press {
                id: one
                required property string modelData
                width: 216; height: 48; bare: true; selected: modelData === root.menu; onPressed: root.menu = modelData
                Glyph { x: 14; anchors.verticalCenter: parent.verticalCenter; width: 22; height: 22; name: S.Menus.all[one.modelData].icon; color: one.front }
                Label { x: 50; width: 140; anchors.verticalCenter: parent.verticalCenter; role: "display"; font.pixelSize: 16; text: S.Menus.all[one.modelData].title; color: one.front }
                // Changed.
                Rectangle { visible: S.Menus.touched(one.modelData); anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } width: 9; height: 9; color: one.front === Theme.ink ? Theme.ink : Theme.acid }
            }
        }
        Item { width: 1; height: 8 }
        Press { width: 216; height: 42; text: "Arrange in place"; onPressed: { S.Settings.close(); S.Menus.edit(root.menu); } }
        Small { width: 216; wrapMode: Text.WordWrap; lineHeight: 1.3; text: "Every submenu also has this, in its bottom right corner." }
    }
    Item {
        id: stage
        x: 248; y: 12; width: root.width - x; height: root.height - y
        readonly property real fits: panel.item ? Math.min(1, width / panel.item.implicitWidth, height / panel.item.implicitHeight) : 1
        function load() { panel.setSource(Qt.resolvedUrl("../popouts/" + S.Popouts.panels[root.menu].file), { embedded: true, most: 1200 }); build.again(); }
        Component.onCompleted: load()
        Connections { target: root; function onMenuChanged() { stage.load(); } }
        Build {
            id: build
            width: panel.width * stage.fits; height: panel.height * stage.fits; x: Math.round((parent.width - width) / 2); from: Qt.vector2d(0, 1)
            Item {
                transformOrigin: Item.TopLeft; scale: stage.fits; width: panel.width; height: panel.height
                Rectangle { anchors.fill: parent; color: Theme.ink; border { width: Theme.stroke; color: Theme.acid } }
                Loader { id: panel; width: item?.implicitWidth ?? 10; height: item?.implicitHeight ?? 10 }
            }
        }
    }
}
