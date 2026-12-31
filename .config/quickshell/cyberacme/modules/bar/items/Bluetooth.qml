import QtQuick
import Quickshell
import qs.theme
import qs.components
import qs.services
import qs.modules.bar

BarItem {
    readonly property int count: BluetoothInfo.connected.length
    available: BluetoothInfo.present
    implicitHeight: 38
    onSecondary: Quickshell.execDetached(["blueman-manager"])
    Glyph { x: parent.count > 0 ? 6 : 14; y: 9; width: 20; height: 20; name: "bluetooth"; color: BluetoothInfo.on ? Theme.bone : Theme.dim }
    Label { visible: parent.count > 0; x: 26; width: 18; y: 10; horizontalAlignment: Text.AlignHCenter; font.bold: true; text: parent.count }
}
