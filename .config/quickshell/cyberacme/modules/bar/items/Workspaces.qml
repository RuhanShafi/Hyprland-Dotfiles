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

    Repeater {
        model: ScriptModel { values: root.list }
        Item {
            id: cell
            required property var modelData
            required property int index
            readonly property bool active: modelData.active
            readonly property color front: active ? Theme.ink : modelData.urgent ? Theme.on(Theme.accent) : Theme.bone
            y: index * root.cell; width: 48; height: root.cell

            Block {
                width: 48; height: root.cell - 2; bottomRight: cell.active ? 10 : 0
                color: cell.active ? Theme.acid : cell.modelData.urgent ? Theme.accent : over.containsMouse ? Theme.tile : "transparent"
            }
            Item {
                id: map
                visible: !bar.tight
                x: 8; y: 6; width: 32; height: 20
                readonly property var windows: S.Workspaces.windows(cell.modelData)
                Rectangle { anchors.fill: parent; visible: map.windows.length === 0; color: "transparent"; border { width: 2; color: cell.front } }
                Repeater {
                    model: map.windows
                    Rectangle {
                        required property var modelData
                        readonly property int endX: Math.round((modelData.x + modelData.w) * 33) - 1
                        readonly property int endY: Math.round((modelData.y + modelData.h) * 21) - 1
                        x: Math.round(modelData.x * 33); y: Math.round(modelData.y * 21)
                        width: Math.max(3, endX - x); height: Math.max(3, endY - y)
                        color: modelData.main ? cell.front : Theme.mix(cell.front, cell.active ? Theme.acid : Theme.ink, cell.active ? 0.38 : 0.6)
                        border { width: modelData.floating ? 1 : 0; color: cell.active ? Theme.acid : Theme.ink }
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
