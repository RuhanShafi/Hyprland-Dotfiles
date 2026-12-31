import QtQuick
import qs.theme
import qs.components
import qs.services
import qs.modules.bar

// Things that are on and easy to forget. Each builds itself when switched on and breaks up when off.
BarItem {
    available: awake.room + caps.room > 0
    implicitHeight: awake.room + caps.room
    onPrimary: if (Awake.on) Awake.toggle()

    component Slot: Item {
        property alias name: glyph.name
        property bool on
        // Keeps its place until the symbol has broken up.
        property real room: on || !glyph.gone ? 34 : 0
        Behavior on room { NumberAnimation { duration: Theme.enter } }
        x: 13; width: 22; height: room
        Glyph { id: glyph; y: 6; width: 22; height: 22; color: Theme.acid; present: parent.on }
    }
    Slot { id: awake; name: "awake"; on: Awake.on }
    Slot { id: caps; name: "caps-lock"; on: Caps.on; y: awake.room }
}
