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
    property string side: Popouts.side // kept too
    readonly property bool top: side === "top"
    readonly property bool open: Popouts.isOpen(name, screen?.name ?? "")
    readonly property bool arranging: panel.item?.arranging ?? false
    readonly property color line: arranging ? Theme.acid : panel.item?.line ?? Theme.accent
    property real at: 0                // kept, because the next popout changes Popouts.at
    Component.onCompleted: { side = Popouts.side; at = Popouts.at; Popouts.wide = implicitWidth; }
    // The editor can go straight from one widget to the next.
    onOpenChanged: if (open) { side = Popouts.side; at = Popouts.at; Popouts.wide = implicitWidth; }
    onImplicitWidthChanged: if (open) Popouts.wide = implicitWidth
    onArrangingChanged: if (open) box.again()

    WlrLayershell.namespace: "cyberacme:popout"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    // "off" when that bar is, and then it hangs from the edge of the screen.
    readonly property string edge: Sides.of(screen.name, side)
    readonly property bool far: edge === "right" || edge === "bottom"
    readonly property bool joined: edge !== "off"
    anchors { top: !(top && far); bottom: top && far; left: top || !far; right: !top && far }
    readonly property real roomX: screen.width - Sides.left(screen.name) - Sides.right(screen.name)
    readonly property real roomY: screen.height - Sides.top(screen.name) - Sides.bottom(screen.name)
    // What a panel unfolds goes on below it, so that what you clicked stays where it is while there is room.
    readonly property real middle: (implicitHeight - (panel.item?.unfolded ?? 0)) / 2
    readonly property real along: top ? Math.round(Math.max(0, Math.min(roomX - implicitWidth, at - implicitWidth / 2)))
        : Math.round(Math.max(0, Math.min(Math.max(8, at - Sides.top(screen.name) - middle), roomY - implicitHeight)))
    margins {
        left: Sides.left(screen.name) + (top ? along : 0); right: Sides.right(screen.name)
        top: Sides.top(screen.name) + (top ? 0 : along); bottom: Sides.bottom(screen.name)
    }
    implicitWidth: panel.item?.implicitWidth || about.width
    implicitHeight: Math.max(60, Math.min(roomY, (panel.item?.implicitHeight ?? 60) + (top && !joined ? Theme.stroke : 0)))
    color: "transparent"
    mask: Region { item: root.open ? box : null }

    HyprlandFocusGrab { active: root.open && root.backingWindowVisible; windows: [root, ...root.bars]; onCleared: if (root.open) Popouts.close() }

    Build {
        id: box
        anchors.fill: parent
        shown: root.open && root.backingWindowVisible
        from: root.top ? Qt.vector2d(0, root.far ? 1 : -1) : Qt.vector2d(root.far ? 1 : -1, 0)
        Block {
            id: frame
            anchors.fill: parent
            outline: root.line
            bottomLeft: root.top ? Theme.cut : 0; topRight: root.top ? 0 : Theme.cut; flipX: !root.top && root.far; flipY: root.top && root.far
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
                Keys.onEscapePressed: if (root.arranging) Menus.editing = ""; else Popouts.close()
                Keys.onDownPressed: step(true)
                Keys.onUpPressed: step(false)
                Keys.onRightPressed: step(true)
                Keys.onLeftPressed: step(false)
                // The panels leave room for the line on the side away from the bar.
                Loader { id: panel; x: !root.top && (root.far || !root.joined) ? Theme.stroke : 0; y: root.top && (root.far || !root.joined) ? Theme.stroke : 0; width: parent.width - (root.top || root.joined ? 0 : Theme.stroke); source: root.about.file; focus: true; onLoaded: { if (item.most !== undefined) item.most = Qt.binding(() => root.roomY); if (item.hangs !== undefined) item.hangs = Qt.binding(() => root.top); } }
            }
            // Joined to the bar, so no line on that side.
            Rectangle {
                visible: root.joined; color: panel.item?.back ?? Theme.ink
                x: root.top ? Theme.stroke : root.far ? parent.width - width : 0; y: !root.top ? Theme.stroke : root.far ? parent.height - height : 0
                width: root.top ? parent.width - 2 * Theme.stroke : Theme.stroke; height: root.top ? Theme.stroke : parent.height - 2 * Theme.stroke
            }
        }
    }
}
