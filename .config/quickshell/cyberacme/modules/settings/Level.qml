import QtQuick
import qs.theme
import qs.config
import qs.components
import qs.services as S

// The bar and number of a setting that is a level.
Item {
    id: root
    property string path
    property real room: 88
    property color color: Theme.bone
    property color empty: Theme.dim
    property real size: 22
    readonly property var entry: S.Settings.entry(path)
    // One that starts at its first step still has a block to show there.
    readonly property real base: entry.from >= 0 && entry.from <= entry.step ? 0 : entry.from
    readonly property real range: entry.to - base
    readonly property var value: Config.value(path)
    implicitHeight: 34
    SegmentBar {
        anchors.verticalCenter: parent.verticalCenter
        width: root.width - root.room; height: 20
        count: Math.min(root.width > 700 ? 60 : 30, Math.round(root.range / root.entry.step))
        editable: true; wheel: !S.Settings.scrolls; step: root.entry.step / root.range; color: root.color; empty: root.empty
        value: (root.value - root.base) / root.range
        onMoved: share => S.Settings.set(root.path, S.Settings.tidy(root.entry, root.base + share * root.range))
    }
    Title { anchors { right: parent.right; verticalCenter: parent.verticalCenter } font.pixelSize: root.size; text: S.Settings.shown(root.path, root.value); color: root.color }
}
