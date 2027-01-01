import QtQuick
import qs.theme
import qs.components
import qs.services as S

// One workspace in the list. The chosen one opens up to show each window.
Item {
    id: root
    required property int index
    property int rank: index           // in the list
    property bool target: false        // a window is being dragged onto it
    signal dragged(var window, point at)
    signal dropped()
    readonly property bool chosen: S.Overview.chosen === index
    readonly property var windows: S.Overview.windows[index]
    readonly property bool here: S.Overview.current === index
    readonly property string number: String(index + 1)
    clip: true

    Rectangle { width: parent.width; height: 1; color: Theme.line; visible: root.rank > 0 && !root.chosen }
    Block { anchors { fill: parent; margins: 2 } visible: root.target; color: Theme.tile; outline: Theme.acid }

    Build {
        anchors.fill: parent; cell: 6; from: Qt.vector2d(0, 1); enter: 260; leave: 140
        shown: !root.chosen
        Label { x: 24; width: 76; height: 80; verticalAlignment: Text.AlignVCenter; role: "display"; font.pixelSize: 44; text: root.number; color: root.windows.length > 0 || root.here ? Theme.bone : Theme.dim }
        Row {
            id: symbols
            anchors { right: parent.right; rightMargin: 24 } y: 27; spacing: 10
            Repeater { model: root.windows.slice(0, 5); AppGlyph { required property var modelData; width: 26; height: 26; app: S.Overview.app(modelData); arrive: false; color: Theme.bone } }
        }
        Label {
            x: 120; y: root.windows.length > 0 ? 16 : 29; width: root.width - 160 - symbols.width; role: "display"; font.pixelSize: 19
            text: root.windows.length > 0 ? [...new Set(root.windows.map(w => S.Apps.title(S.Overview.app(w))))].join(", ") : "Empty"; color: root.windows.length > 0 ? Theme.bone : Theme.quiet
        }
        Label { x: 120; y: 46; width: root.width - 160 - symbols.width; font.pixelSize: 14; text: root.windows.map(w => w.title).join(", "); color: Theme.mix(Theme.quiet, Theme.bone, 0.3) }
    }

    Build {
        anchors.fill: parent; cell: 8; from: Qt.vector2d(0, 1); enter: 280; leave: 140
        shown: root.chosen
        Label { x: 24; y: 8; width: 160; role: "display"; font.pixelSize: root.index === 9 ? 96 : 128; text: root.number; color: Theme.ink }
        Label { x: 28; y: 192; width: 150; font.pixelSize: 14; text: root.here ? "You are here" : root.windows.length === 1 ? "1 window" : root.windows.length + " windows"; color: Theme.ink }
        Label { visible: root.windows.length === 0; x: 200; y: 30; role: "display"; font.pixelSize: 26; text: "Empty"; color: Theme.ink }
        Label { visible: root.windows.length === 0; x: 200; y: 70; font.pixelSize: 15; text: "Drag a window here, or go there to start fresh"; color: Theme.ink }
        ListView {
            id: list
            x: 188; y: 18; width: root.width - 212; height: 208; clip: true; interactive: false
            model: root.windows
            readonly property int wanted: root.chosen ? S.Overview.picked : -1
            onWantedChanged: if (wanted >= 0) positionViewAtIndex(wanted, ListView.Contain)
            delegate: Rectangle {
                id: entry
                required property var modelData
                required property int index
                readonly property bool lit: root.chosen && (S.Overview.picked === index || spot.containsMouse)
                readonly property color front: lit ? Theme.acid : Theme.ink
                width: list.width; height: 52; color: lit ? Theme.ink : "transparent"
                AppGlyph { x: 14; anchors.verticalCenter: parent.verticalCenter; width: 28; height: 28; app: S.Overview.app(entry.modelData); color: entry.front; arrive: false }
                Label { id: called; x: 58; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, 260); role: "display"; font.pixelSize: 21; text: S.Apps.title(S.Overview.app(entry.modelData)); color: entry.front }
                Label { anchors { left: called.right; leftMargin: 24; right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } horizontalAlignment: Text.AlignRight; font.pixelSize: 14; text: entry.modelData.title; color: entry.front }
                MouseArea {
                    id: spot
                    anchors.fill: parent; hoverEnabled: true; preventStealing: true; cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                    property point from
                    property bool moving: false
                    onPressed: mouse => { from = Qt.point(mouse.x, mouse.y); moving = false; }
                    onPositionChanged: mouse => {
                        if (!(pressedButtons & Qt.LeftButton)) return;
                        if (!moving && Math.abs(mouse.x - from.x) + Math.abs(mouse.y - from.y) > 10) moving = true;
                        if (moving) root.dragged(entry.modelData, mapToItem(null, mouse.x, mouse.y));
                    }
                    onReleased: if (moving) root.dropped()
                    onCanceled: if (moving) root.dropped()
                    onClicked: mouse => { if (moving) return; if (mouse.button === Qt.MiddleButton) S.Closing.close(entry.modelData); else S.Overview.goWindow(entry.modelData); }
                }
            }
        }
        Label { visible: list.count > 4; anchors { right: parent.right; rightMargin: 40 } y: 226; font.pixelSize: 12; text: (list.count - 4) + " more, use Left and Right"; color: Theme.ink }
    }
}
