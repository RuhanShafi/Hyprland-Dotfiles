import QtQuick
import qs.theme
import qs.services
import qs.modules.bar

// A line between widgets.
BarItem {
    id: root
    readonly property string style: Widgets.get(moduleId, "style") ?? "line"
    readonly property int pieces: style === "line" ? 1 : style === "blocks" ? 4 : 1
    interactive: false; highlight: false
    implicitWidth: bar.horizontal ? 14 : 48; implicitHeight: 14
    Grid {
        anchors.centerIn: parent; columns: root.bar.horizontal ? 1 : root.pieces; spacing: 2
        Repeater {
            model: root.pieces
            Rectangle {
                readonly property int long: root.style === "line" ? (root.bar.horizontal ? 16 : 28) : root.style === "blocks" ? (root.bar.horizontal ? 3 : 5) : 4
                readonly property int thick: root.style === "line" ? 2 : root.style === "blocks" ? 3 : 4
                width: root.bar.horizontal ? thick : long; height: root.bar.horizontal ? long : thick; color: Theme.steel
            }
        }
    }
}
