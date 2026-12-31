import QtQuick
import qs.theme
import qs.config

// A row of actions. If they do not all fit, it slides to keep the chosen one in view.
Item {
    id: root
    property var list: []              // names
    property int chosen: 0
    signal run(int index)
    signal choose(int index)
    height: 50; clip: true
    Row {
        readonly property Item now: { all.count; return all.itemAt(root.chosen); }
        x: now && width > root.width ? Math.min(0, Math.max(root.width - width, root.width / 2 - now.x - now.width / 2)) : 0
        Behavior on x { enabled: Config.motion.enabled; NumberAnimation { duration: Theme.enter; easing.type: Easing.OutCubic } }
        spacing: 10
        Repeater {
            id: all
            model: root.list
            Action { required property string modelData; required property int index; text: modelData; chosen: index === root.chosen; onClicked: root.run(index); onHovered: if (!chosen) root.choose(index) }
        }
    }
}
