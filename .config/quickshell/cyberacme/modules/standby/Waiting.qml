import QtQuick
import Quickshell
import qs.theme
import qs.components
import qs.modules.notifications
import qs.services as S

// Every notification in full, newest first, resting on the plate below and growing up from it.
Item {
    id: root
    property bool down: false          // grows down from the top instead
    property bool typing: false        // the pointer is over one you can answer
    ListView {
        id: list
        y: root.down ? 0 : parent.height - height
        width: parent.width; height: Math.min(parent.height, contentHeight)
        spacing: 8; clip: true; boundsBehavior: Flickable.StopAtBounds
        interactive: contentHeight > height
        model: ScriptModel { values: S.Notifications.list }
        delegate: Build {
            id: slot
            required property var modelData
            width: 600; height: card.implicitHeight
            from: Qt.vector2d(0, 1); enter: 420
            Card {
                id: card
                width: 600; height: implicitHeight
                entry: slot.modelData; light: !entry.seen; most: 4
                onHoveredChanged: root.typing = hovered && entry.reply
            }
        }
        onCountChanged: positionViewAtBeginning()
    }
    Rectangle {
        visible: list.contentHeight > list.height + 1; x: 604; y: list.y; width: 6; height: list.height; color: Theme.ink
        Rectangle { width: 6; height: Math.max(40, parent.height * list.visibleArea.heightRatio); y: (parent.height - height) * Math.max(0, Math.min(1, list.visibleArea.yPosition / Math.max(0.001, 1 - list.visibleArea.heightRatio))); color: S.Standby.accent }
    }
}
