import QtQuick
import qs.theme
import qs.services as S

// Where you are among the pages: one mark for each, tall for the ones you can see.
Row {
    id: root
    property int page: 0
    property int reach: 4
    readonly property int count: S.Settings.pages.length
    height: 20; spacing: 5
    Repeater {
        model: root.count
        Rectangle {
            id: mark
            required property int index
            readonly property int away: Math.min(Math.abs(index - root.page), root.count - Math.abs(index - root.page))
            anchors.bottom: parent?.bottom
            width: away === 0 ? 34 : 12; height: away === 0 ? 20 : away <= root.reach ? 14 : 6
            color: away === 0 || over.containsMouse ? Theme.acid : away <= root.reach ? Theme.bone : Theme.steel
            MouseArea { id: over; x: -2; y: parent.height - 30; width: parent.width + 5; height: 36; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: S.Settings.show(mark.index) }
        }
    }
}
