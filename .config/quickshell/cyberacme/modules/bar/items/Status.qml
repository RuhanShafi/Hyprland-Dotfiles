import QtQuick
import qs.theme
import qs.components
import qs.services
import qs.modules.bar

// Things that are on and easy to forget. Each builds itself when switched on and breaks up when off.
BarItem {
    id: root
    readonly property bool lying: bar.horizontal
    available: awake.room + caps.room > 0
    implicitWidth: awake.room + caps.room; implicitHeight: implicitWidth

    component Slot: Item {
        property alias name: glyph.name
        property bool on
        // Keeps its place until the symbol has broken up.
        property real room: on || !glyph.gone ? 34 : 0
        Behavior on room { NumberAnimation { duration: Theme.enter } }
        x: root.lying ? 0 : 13; width: root.lying ? room : 22; height: root.lying ? root.height : room
        Glyph { id: glyph; x: root.lying ? 6 : 0; y: root.lying ? Math.round((root.height - 22) / 2) : 6; width: 22; height: 22; color: Theme.acid; present: parent.on }
    }
    Slot { id: awake; name: "awake"; on: Awake.on }
    Slot { id: caps; name: "caps-lock"; on: Caps.on; x: root.lying ? awake.room : 13; y: root.lying ? 0 : awake.room }
}
