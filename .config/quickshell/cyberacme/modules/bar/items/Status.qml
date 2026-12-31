import QtQuick
import qs.theme
import qs.components
import qs.services
import qs.modules.bar

// Things that are on and easy to forget. Gone when none are.
BarItem {
    available: Awake.on || Caps.on
    implicitHeight: (Awake.on ? 34 : 0) + (Caps.on ? 34 : 0)
    onPrimary: if (Awake.on) Awake.toggle()
    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        Repeater {
            model: [Awake.on ? "awake" : "", Caps.on ? "caps-lock" : ""].filter(name => name)
            Item {
                required property string modelData
                width: 22; height: 34
                Glyph { y: 6; width: 22; height: 22; name: parent.modelData; color: Theme.acid }
            }
        }
    }
}
