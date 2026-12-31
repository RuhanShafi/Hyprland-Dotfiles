import QtQuick
import Quickshell
import Quickshell.Wayland

// Invisible. Keeps apps clear of a bar, so the bar itself can overlap the corner.
PanelWindow {
    property int size: 0
    property bool side: false          // true for the left edge, false for the top
    WlrLayershell.namespace: "cyberacme:reserve"
    anchors { top: true; left: true; right: !side; bottom: side }
    implicitWidth: 1; implicitHeight: 1
    exclusiveZone: size
    color: "transparent"
    mask: Region {}
}
