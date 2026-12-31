import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.theme
import qs.config
import qs.components
import qs.services

// The window every popout sits in. Hangs from the bar it was opened from, in line with its item.
PanelWindow {
    id: root
    required property string name
    required property var bars
    readonly property var about: Popouts.panels[name]
    readonly property bool top: about.bar === "top"
    readonly property bool open: Popouts.isOpen(name, screen?.name ?? "")
    readonly property color line: panel.item?.line ?? Theme.accent
    property real at: 0                // kept, because the next popout changes Popouts.at
    Component.onCompleted: at = Popouts.at

    WlrLayershell.namespace: "cyberacme:popout"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; left: true }
    readonly property real roomX: screen.width - Config.bar.railSize
    readonly property real roomY: screen.height - Config.bar.topSize
    margins {
        left: Config.bar.railSize + (top ? Math.round(Math.max(0, Math.min(roomX - implicitWidth, at - implicitWidth / 2))) : 0)
        top: Config.bar.topSize + (top ? 0 : Math.round(Math.max(8, Math.min(roomY - implicitHeight, at - Config.bar.topSize - implicitHeight / 2))))
    }
    implicitWidth: about.width
    implicitHeight: Math.max(60, Math.min(roomY, panel.item?.implicitHeight ?? 60))
    color: "transparent"
    mask: Region { item: root.open ? box : null }

    HyprlandFocusGrab { active: root.open && root.backingWindowVisible; windows: [root, ...root.bars]; onCleared: if (root.open) Popouts.close() }

    Build {
        id: box
        anchors.fill: parent
        shown: root.open && root.backingWindowVisible
        from: root.top ? Qt.vector2d(0, -1) : Qt.vector2d(-1, 0)
        Block {
            id: frame
            anchors.fill: parent
            outline: root.line
            bottomLeft: root.top ? Theme.cut : 0; topRight: root.top ? 0 : Theme.cut
            FocusScope {
                id: scope
                anchors.fill: parent
                focus: true
                function step(forward) {
                    if (!Popouts.keys) { Popouts.keys = true; if (scope.Window.activeFocusItem?.activeFocusOnTab) return; }
                    const now = scope.Window.activeFocusItem ?? panel.item;
                    now?.nextItemInFocusChain(forward)?.forceActiveFocus();
                }
                Keys.onTabPressed: step(true)
                Keys.onBacktabPressed: step(false)
                Keys.onEscapePressed: Popouts.close()
                Keys.onDownPressed: step(true)
                Keys.onUpPressed: step(false)
                Keys.onRightPressed: step(true)
                Keys.onLeftPressed: step(false)
                Loader { id: panel; width: parent.width; source: root.about.file; focus: true }
            }
            // Joined to the bar, so no line on that side.
            Rectangle {
                color: panel.item?.back ?? Theme.ink
                x: root.top ? Theme.stroke : 0; y: root.top ? 0 : Theme.stroke
                width: root.top ? parent.width - 2 * Theme.stroke : Theme.stroke; height: root.top ? Theme.stroke : parent.height - 2 * Theme.stroke
            }
        }
    }
}
