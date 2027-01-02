import QtQuick
import qs.theme
import qs.components
import qs.services
import qs.config
import qs.modules.bar

// Signal, then upload above the line and download below it.
BarItem {
    id: root
    readonly property color front: tone
    readonly property color soft: mood === 0 ? Theme.quiet : tone
    readonly property string way: Widgets.get("network", "way")
    readonly property int shield: Vpn.on ? 26 : 0
    implicitWidth: !Network.online ? 104 : (bar.tight ? 206 : 262) + shield - (way === "both" ? 0 : 60)
    Glyph {
        x: 16; anchors.verticalCenter: parent.verticalCenter; width: 18; height: 18
        name: !Network.online ? "wifi-off" : Network.isWired ? "ethernet" : "wifi"; color: root.front
    }
    Label {
        x: 42 + root.shield; anchors.verticalCenter: parent.verticalCenter
        font { bold: true; pixelSize: 14 }
        text: !Network.online ? "Offline" : Network.isWired ? "LAN" : Network.signal + "%"; color: root.front
    }
    Loader { active: Vpn.on && Network.online; x: 40; anchors.verticalCenter: parent.verticalCenter; width: 18; height: 18; sourceComponent: Glyph { name: "vpn"; color: root.front } }
    Repeater {
        model: Network.online && !root.bar.tight ? Network.keep : 0
        Item {
            required property int index
            readonly property int offset: Network.upHistory.length - Network.keep + index
            readonly property int up: Math.round((Network.upHistory[offset] ?? 0) * 8)
            readonly property int down: Math.round((Network.downHistory[offset] ?? 0) * 11)
            x: 78 + root.shield + index * 4
            Rectangle { visible: root.way !== "down"; y: 14 - height; width: 3; height: Math.max(1, parent.up); color: Theme.quiet }
            Rectangle { visible: root.way !== "up"; y: 16; width: 3; height: Math.max(1, parent.down); color: Theme.bone }
        }
    }
    component Speed: Item {
        property string icon
        property real value
        width: 54; height: root.height; visible: Network.online
        Glyph { anchors.verticalCenter: parent.verticalCenter; width: 14; height: 14; name: parent.icon; color: Theme.quiet }
        Label { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 14; text: Widgets.speed(parent.value) }
    }
    Speed { anchors { right: parent.right; rightMargin: root.way === "both" ? 70 : 10 }
        visible: Network.online && root.way !== "down"
        icon: "upload"; value: Network.up }
    Speed { anchors { right: parent.right; rightMargin: 10 }
        visible: Network.online && root.way !== "up"
        icon: "download"; value: Network.down }
}
