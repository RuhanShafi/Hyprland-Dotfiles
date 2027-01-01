import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services

// Invisible. Keeps apps clear of a bar, so that the bar itself can go anywhere. The rail's stays when
// that is off: Hyprland's scripts look for it to know that the shell is running.
PanelWindow {
    id: root
    property int size: 0
    property string edge: "top"
    WlrLayershell.namespace: "cyberacme:reserve"
    anchors { top: edge !== "bottom"; bottom: edge !== "top"; left: edge !== "right"; right: edge !== "left" }
    implicitWidth: 1; implicitHeight: 1
    exclusiveZone: size
    color: "transparent"
    mask: Region {}
    IdleInhibitor { window: root; enabled: Awake.on }
}
