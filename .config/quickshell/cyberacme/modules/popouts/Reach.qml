import QtQuick
import qs.theme
import qs.components

// Who can open it: "here", "network" or "tailscale".
Item {
    id: root
    property string who: "here"
    property color color: who === "network" ? Theme.accent : Theme.quiet
    implicitWidth: 26 + says.implicitWidth; implicitHeight: 18
    Glyph { width: 18; height: 18; name: root.who === "here" ? "monitor" : root.who === "network" ? "wifi" : "vpn"; color: root.color }
    Label { id: says; x: 26; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 13; text: root.who === "here" ? "Only here" : root.who === "network" ? "Your network" : "Tailscale"; color: root.color }
}
