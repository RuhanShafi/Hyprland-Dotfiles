import QtQuick
import qs.theme
import qs.components
import qs.services as S

// One notification in full. `light` is for new ones in the list.
Item {
    id: root
    required property var entry
    property bool light: false
    property bool popup: false
    property bool far: false           // comes out of a bar on the right
    property bool swipe: true
    property int most: 6               // lines of text
    readonly property color back: light ? Theme.bone : popup ? Theme.ink : Theme.tile
    readonly property color front: light ? Theme.ink : Theme.bone
    readonly property color soft: light ? Theme.mix(Theme.ink, Theme.bone, 0.35) : Theme.quiet
    readonly property color mark: entry.critical ? Theme.signal : Theme.accent
    readonly property bool hovered: over.hovered
    readonly property int across: width - 48 - (picture.visible ? 72 : 0)
    readonly property bool canType: entry.reply && !popup
    readonly property bool hasButtons: entry.actions.length > 0 || entry.code !== "" || (entry.reply && popup)
    implicitHeight: words.y + words.height + (canType || hasButtons ? tools.height + 12 : 0) + 16
    HoverHandler { id: over }

    function when(time) {
        const at = new Date(time), clock = Qt.formatTime(at, "HH:mm");
        return at.toDateString() === new Date().toDateString() ? clock : Qt.formatDate(at, "ddd ") + clock;
    }

    Item {
        id: card
        width: parent.width; height: parent.height
        opacity: 1 - Math.min(0.7, Math.abs(x) / width)
        Block { anchors.fill: parent; color: root.back; outline: root.popup ? root.mark : "transparent"; topRight: root.popup ? 20 : 0; flipX: root.far }
        Rectangle { x: root.far ? parent.width - 8 : 0; width: 8; height: parent.height; color: root.mark; visible: root.light || root.popup || root.entry.critical }
        MouseArea {
            anchors.fill: parent
            cursorShape: root.entry.opens ? Qt.PointingHandCursor : Qt.ArrowCursor
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton
            drag { target: root.swipe ? card : null; axis: Drag.XAxis; minimumX: root.far ? -root.width : 0; maximumX: root.far ? 0 : root.width; threshold: 8 }
            property bool moved: false
            onPressed: moved = false
            onPositionChanged: if (drag.active) moved = true
            onReleased: if (moved && Math.abs(card.x) > root.width * 0.3) S.Notifications.dismiss(root.entry); else card.x = 0
            onCanceled: card.x = 0
            onClicked: event => {
                if (moved) return;
                if (event.button === Qt.MiddleButton) S.Notifications.dismiss(root.entry);
                else if (root.entry.opens) S.Notifications.open(root.entry);
                else if (root.popup) root.entry.up = false;
            }
        }
        AppGlyph { x: 24; y: 16; width: 22; height: 22; visible: root.entry.app !== "system"; app: root.entry.app; color: root.front }
        Glyph { x: 24; y: 16; width: 22; height: 22; visible: root.entry.app === "system"; name: "bell"; color: root.front }
        Label { x: 58; y: 17; width: root.width - 170; role: "display"; font.pixelSize: 17; text: root.entry.name; color: root.front }
        Label { anchors { right: parent.right; rightMargin: 24 } y: 18; visible: !root.hovered; font.pixelSize: 14; text: root.when(root.entry.time); color: root.soft }
        Press { anchors { right: parent.right; rightMargin: 16 } y: 11; width: 32; height: 32; visible: root.hovered; icon: "close"; base: root.back; onPressed: S.Notifications.dismiss(root.entry) }

        Rectangle {
            id: picture
            anchors { right: parent.right; rightMargin: 24 } y: 50; width: 56; height: 56; color: Theme.tile
            visible: root.entry.image !== "" && photo.ready
            Picture { id: photo; anchors.fill: parent; source: root.entry.image; detail: Qt.size(112, 112) }
        }
        Column {
            id: words
            x: 24; y: 50; width: root.across; spacing: 4
            height: Math.max(implicitHeight, picture.visible ? 56 : 0)
            Label { width: parent.width; visible: text !== ""; font.bold: true; wrapMode: Text.Wrap; maximumLineCount: 2; text: root.entry.title; color: root.front }
            Label { width: parent.width; visible: text !== ""; font.pixelSize: 14; lineHeight: 1.15; wrapMode: Text.Wrap; maximumLineCount: root.most; text: root.entry.body; color: root.front }
        }
        Column {
            id: tools
            x: 24; y: words.y + words.height + 12; width: root.width - 48; spacing: 8
            visible: root.canType || root.hasButtons
            Rectangle {
                id: field
                visible: root.canType
                width: parent.width; height: 42
                color: root.light ? Theme.mix(Theme.bone, Theme.ink, 0.1) : Theme.ink
                TextInput {
                    id: answer
                    anchors { fill: parent; leftMargin: 14; rightMargin: 96 }
                    verticalAlignment: TextInput.AlignVCenter; clip: true; activeFocusOnTab: true
                    font { family: Theme.mono; pixelSize: 15 } color: root.front; selectionColor: Theme.acid; selectedTextColor: Theme.ink
                    onAccepted: S.Notifications.answer(root.entry, text)
                    readonly property bool wanted: root.canType && S.Notifications.answering === root.entry
                    onWantedChanged: if (wanted) forceActiveFocus()
                    Component.onCompleted: if (wanted) forceActiveFocus()
                }
                Label { x: 14; width: parent.width - 110; anchors.verticalCenter: parent.verticalCenter; visible: answer.text === ""; text: root.entry.hint; color: root.soft }
                Press { anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter } width: 82; height: 34; text: "Send"; base: root.light ? Theme.ink : Theme.tile; enabled: answer.text.trim() !== ""; onPressed: answer.accepted() }
            }
            Flow {
                id: buttons
                width: parent.width; spacing: 6
                visible: root.hasButtons
                Press { visible: root.entry.reply && root.popup; text: "Reply"; onPressed: { S.Notifications.answering = root.entry; S.Popouts.openFrom("notifications"); } }
                Press { visible: root.entry.code !== ""; text: "Copy " + root.entry.code; base: root.light ? Theme.ink : root.popup ? Theme.tile : Theme.ink; onPressed: S.Notifications.copyCode(root.entry) }
                Repeater {
                    model: Math.min(4, root.entry.actions.length)
                    Press {
                        required property int index
                        readonly property var action: root.entry.actions[index] ?? null
                        width: Math.min(implicitWidth, buttons.width); clip: true
                        text: action?.text ?? ""; base: root.light ? Theme.ink : root.popup ? Theme.tile : Theme.ink
                        onPressed: S.Notifications.act(root.entry, action)
                    }
                }
            }
        }
    }
}
