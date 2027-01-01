import QtQuick
import Quickshell
import qs.theme
import qs.components
import qs.services as S
import qs.modules.bar

BarItem {
    id: root
    readonly property var list: S.Workspaces.shown(bar.monitor)
    // Drops the window maps when a short screen has no room for them.
    readonly property int cell: bar.tight ? 26 : 50
    implicitHeight: list.length * cell + 10
    interactive: true; highlight: false
    onScrolled: by => S.Workspaces.step(bar.monitor, -by)

    // The green block slides to the workspace you pick.
    readonly property int current: list.findIndex(w => w.active)
    Block {
        id: mark
        property bool settled: false
        visible: root.current >= 0
        y: Math.max(0, root.current) * root.cell; width: 48; height: root.cell - 2; bottomRight: 10; flipX: root.far; color: Theme.acid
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
            property color front: active ? Theme.ink : modelData.urgent ? Theme.on(Theme.accent) : Theme.bone
            y: index * root.cell; width: 48; height: root.cell
            Behavior on y { NumberAnimation { duration: Theme.enter; easing.type: Easing.OutCubic } }
            Behavior on front { ColorAnimation { duration: Theme.quick } }

            Block {
                width: 48; height: root.cell - 2
                color: cell.modelData.urgent && !cell.active ? Theme.accent : over.containsMouse && !cell.active ? Theme.tile : "transparent"
            }
            Item {
                id: map
                visible: !bar.tight
                x: 8; y: 6; width: 32; height: 20
                readonly property var windows: S.Workspaces.windows(cell.modelData)
                // One window: just its symbol. None: the crosshair.
                AppGlyph {
                    y: -3; width: 32; height: 24; present: map.windows.length < 2; visible: !gone
                    app: map.windows[0]?.app ?? ""; color: cell.front; alive: cell.active
                }
                // Several: their layout, rebuilt whenever a window comes or goes.
                readonly property int many: windows.length > 1 ? windows.length : 0
                onManyChanged: if (many > 0) tiles.again()
                Build {
                    id: tiles
                    width: 32; height: 20; cell: 2; shown: map.many > 0
                    Repeater {
                        model: map.windows.length > 1 ? map.windows : []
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
            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                y: bar.tight ? 3 : 28
                role: "display"; font.pixelSize: 16; color: cell.front; text: S.Workspaces.label(cell.modelData)
            }
            MouseArea {
                id: over
                anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                onClicked: S.Workspaces.go(cell.modelData)
            }
        }
    }
}
