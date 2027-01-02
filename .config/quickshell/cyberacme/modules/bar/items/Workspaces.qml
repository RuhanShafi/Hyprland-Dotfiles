import QtQuick
import Quickshell
import qs.theme
import qs.components
import qs.services as S
import qs.modules.bar

BarItem {
    id: root
    readonly property var everyone: S.Workspaces.shown(bar.monitor, S.Widgets.get("workspaces", "count"))
    readonly property bool dots: look === "dots"
    readonly property bool alone: look === "one"
    readonly property bool maps: look === "windows" && !bar.tight
    readonly property var list: alone ? everyone.filter(w => w.active) : everyone
    // Drops the window maps when a short screen has no room for them.
    readonly property bool lying: bar.horizontal
    readonly property bool worded: names.some(n => n !== "")
    readonly property int cell: lying ? (maps ? (worded ? 92 : 62) : look === "icons" ? 36 : dots ? 18 : alone ? (worded ? 104 : 72) : worded ? 62 : 28) : maps ? 50 : look === "icons" ? 38 : look === "numbers" ? 30 : dots ? 18 : alone ? 48 : 26
    // The dot of the one in view is longer.
    readonly property int longer: dots && current >= 0 ? 14 : 0
    function start(index) { return index * cell + (current >= 0 && index > current ? longer : 0); }
    readonly property var names: S.Widgets.get("workspaces", "names").split(",").map(n => n.trim())
    function called(workspace) { const n = S.Workspaces.label(workspace); return names[n - 1] || String(n); }
    implicitWidth: list.length * cell + longer + 8; implicitHeight: list.length * cell + longer + 10
    interactive: true; highlight: false

    // The green block slides to the workspace you pick.
    readonly property int current: list.findIndex(w => w.active)
    Block {
        id: mark
        property bool settled: false
        visible: root.current >= 0
        readonly property real along: Math.max(0, root.current) * root.cell + (root.dots ? 4 : 0)
        x: root.lying ? along : root.dots ? 19 : 0; y: !root.lying ? along : root.dots ? Math.round((root.height - 10) / 2) : 0
        width: root.lying ? (root.dots ? 24 : root.cell - 2) : root.dots ? 10 : 48; height: root.lying ? (root.dots ? 10 : root.height) : root.dots ? 24 : root.cell - 2
        bottomRight: root.dots ? 0 : 10; flipX: root.far && !root.lying; flipY: root.far && root.lying; color: Theme.acid
        Behavior on x { enabled: mark.settled; NumberAnimation { duration: Theme.enter; easing.type: Easing.OutCubic } }
        Behavior on y { enabled: mark.settled; NumberAnimation { duration: Theme.enter; easing.type: Easing.OutCubic } }
        Timer { interval: 500; running: mark.visible; onTriggered: mark.settled = true }
    }
    Repeater {
        model: ScriptModel { values: root.list }
        Item {
            id: cell
            required property var modelData
            required property int index
            readonly property bool active: modelData.active
            property color front: active ? Theme.ink : modelData.urgent ? Theme.on(Theme.accent) : modelData.toplevels.values.length > 0 ? Theme.bone : Theme.quiet
            x: root.lying ? root.start(index) : 0; y: root.lying ? 0 : root.start(index)
            readonly property real long: root.cell + (active ? root.longer : 0)
            width: root.lying ? long : 48; height: root.lying ? root.height : long
            Behavior on x { NumberAnimation { duration: Theme.enter; easing.type: Easing.OutCubic } }
            Behavior on y { NumberAnimation { duration: Theme.enter; easing.type: Easing.OutCubic } }
            Behavior on front { ColorAnimation { duration: Theme.quick } }

            Rectangle { visible: root.dots && !cell.active; x: root.lying ? 4 : 19; y: root.lying ? Math.round((root.height - 10) / 2) : 4; width: 10; height: 10; color: cell.modelData.urgent ? Theme.accent : over.containsMouse ? Theme.bone : cell.modelData.toplevels.values.length > 0 ? Theme.steel : Theme.dim }
            Block {
                visible: !root.dots; width: root.lying ? root.cell - 2 : 48; height: root.lying ? root.height : root.cell - 2
                color: cell.modelData.urgent && !cell.active ? Theme.accent : over.containsMouse && !cell.active ? Theme.tile : "transparent"
            }
            Item {
                id: map
                visible: root.maps
                x: root.lying ? root.cell - 38 : 8; y: root.lying ? Math.round((root.height - 20) / 2) : 6; width: 32; height: 20
                readonly property var windows: S.Workspaces.windows(cell.modelData)
                // One window: just its symbol. None: the crosshair.
                AppGlyph {
                    y: -3; width: 32; height: 24; present: !map.small; visible: !gone
                    app: (map.windows.find(w => w.main) ?? map.windows[0])?.app ?? ""; color: cell.front; alive: cell.active
                }
                // Several: their layout, rebuilt whenever a window comes or goes.
                readonly property bool small: windows.length > 1 && S.Widgets.get("workspaces", "map")
                readonly property int many: small ? windows.length : 0
                onManyChanged: if (many > 0) tiles.again()
                Build {
                    id: tiles
                    width: 32; height: 20; cell: 2; shown: map.many > 0
                    Repeater {
                        model: map.small ? map.windows : []
                        Rectangle {
                            required property var modelData
                            readonly property int endX: Math.round((modelData.x + modelData.w) * 33) - 1
                            readonly property int endY: Math.round((modelData.y + modelData.h) * 21) - 1
                            x: Math.round(modelData.x * 33); y: Math.round(modelData.y * 21)
                            width: Math.max(3, endX - x); height: Math.max(3, endY - y)
                            color: modelData.main ? cell.front : Theme.mix(cell.front, cell.active ? Theme.acid : Theme.ink, cell.active ? 0.38 : 0.6)
                            border { width: modelData.floating ? 1 : 0; color: cell.active ? Theme.acid : Theme.ink }
                            AppGlyph {
                                anchors.centerIn: parent
                                width: Math.min(14, parent.width - 2, parent.height - 2); height: width
                                visible: width >= 5; app: parent.modelData.app
                                alive: cell.active && parent.modelData.main; arrive: false
                                color: cell.active ? Theme.acid : Theme.ink
                            }
                        }
                    }
                }
            }
            // The app you used last there.
            Loader {
                active: root.look === "icons"; x: root.lying ? 5 : 11; y: root.lying ? Math.round((root.height - 24) / 2) : 5; width: root.lying ? 24 : 26; height: width
                sourceComponent: AppGlyph { app: (map.windows.find(w => w.main) ?? map.windows[0])?.app ?? ""; color: cell.front; alive: cell.active; arrive: false }
            }
            Label {
                visible: !root.dots && root.look !== "icons"
                x: 3; width: !root.lying ? 42 : root.maps ? root.cell - 44 : root.alone ? root.cell - 46 : root.cell - 8; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideNone
                y: root.lying ? Math.round((root.height - height) / 2) + 1 : root.maps ? 28 : root.alone ? 5 : root.look === "numbers" ? 5 : 3
                role: "display"; font.pixelSize: root.alone ? 22 : 16; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 9
                color: cell.front; text: root.called(cell.modelData)
            }
            Label { visible: root.alone; x: root.lying ? root.cell - 44 : 0; width: root.lying ? 38 : 48; y: root.lying ? Math.round((root.height - height) / 2) + 1 : 29; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 11; color: cell.front; text: "of " + root.everyone.length }
            MouseArea {
                id: over
                anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                onClicked: S.Workspaces.go(cell.modelData)
            }
        }
    }
}
