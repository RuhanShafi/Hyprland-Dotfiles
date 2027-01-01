import QtQuick
import qs.theme
import qs.config
import qs.components

// A window as Hyprland draws it with the current settings, `zoom` times its size.
Item {
    id: root
    property real zoom: 1
    property color color: Theme.ink
    property color edge: Theme.acid
    readonly property real corner: Config.windows.corners === "square" ? 0 : Config.windows.corner * zoom
    readonly property real border: Config.windows.border * zoom
    readonly property bool round: Config.windows.corners === "round"
    Rectangle { visible: root.round; anchors.fill: parent; color: root.color; radius: root.corner; border { width: root.border; color: root.edge } }
    Block { visible: !root.round; anchors.fill: parent; color: root.color; outline: root.edge; outlineWidth: root.border; topLeft: root.corner; topRight: root.corner; bottomLeft: root.corner; bottomRight: root.corner }
}
