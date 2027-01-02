import QtQuick
import Quickshell
import qs.theme
import qs.components
import qs.services

// A widget in any look but its first: the parts from services/Looks.qml, in a row or a column.
Item {
    id: root
    property string name
    property string look
    property bool tall: false
    property bool moved: false
    property color front: Theme.bone
    readonly property color soft: front === Theme.bone ? Theme.quiet : front
    property string extra: ""
    readonly property var parts: { const p = Looks.parts(name, look, moved, tall); return extra === "" ? p : p.concat([{ k: tall ? "r" : "s", v: extra, max: tall ? 200 : 320, soft: true }]); }
    readonly property int size: parts.length
    implicitWidth: tall ? 48 : grid.width + 24; implicitHeight: tall ? grid.height + 18 : 30
    // A battery lying down, with its charge as blocks.
    component Flat: Item {
        property real level
        property color color
        property color empty
        Rectangle { width: parent.width - 4; height: parent.height; color: "transparent"; border { width: 2; color: parent.color } }
        Rectangle { x: parent.width - 4; y: 5; width: 4; height: parent.height - 10; color: parent.color }
        SegmentBar { x: 4; y: 4; width: parent.width - 12; height: parent.height - 8; count: 8; spacing: 1; value: parent.level; color: parent.color; empty: parent.empty }
    }
    Grid {
        id: grid
        anchors.centerIn: parent; columns: root.tall ? 1 : 20; spacing: root.tall ? 4 : 8
        horizontalItemAlignment: Grid.AlignHCenter; verticalItemAlignment: Grid.AlignVCenter
        Repeater {
            // By place and kind, so that a new reading does not build them all again.
            model: ScriptModel { values: root.parts.map((p, i) => i + p.k) }
            Item {
                id: part
                required property int index
                required property string modelData
                readonly property var p: root.parts[index] ?? ({ k: "", v: "" })
                readonly property string kind: modelData.slice(-1)
                readonly property bool words: "tsd".includes(kind)
                // Long words are shortened, and on the vertical bar they make themselves smaller first.
                width: words ? Math.max(p.least ?? 0, Math.min(root.tall ? 44 : p.max ?? 400, Math.ceil(Math.max(text.implicitWidth, hold.advanceWidth)))) : kind === "g" ? (p.small ? 14 : root.tall ? 20 : 18) : kind === "c" ? (root.tall ? 32 : 24) : kind === "h" ? (root.tall ? 38 : 48) : kind === "r" ? 20 : kind === "y" ? 46 : root.tall ? 38 : p.n * 6
                height: words ? 18 : kind === "g" || kind === "c" ? width : kind === "r" ? Math.min(p.max ?? 150, Math.ceil(side.advanceWidth) + 2) : kind === "h" || kind === "y" ? 18 : root.tall ? 12 : 14
                // As wide as it gets with other digits, so that the clock keeps still.
                TextMetrics { id: hold; text: part.words ? String(part.p.v).replace(/\d/g, "0") : ""; font: text.font }
                Label {
                    id: text
                    visible: part.words; width: parent.width; anchors { verticalCenter: parent.verticalCenter; verticalCenterOffset: part.kind === "d" ? 1 : 0 }
                    horizontalAlignment: root.tall ? Text.AlignHCenter : Text.AlignLeft
                    role: part.kind === "d" ? "display" : "mono"
                    font { pixelSize: part.kind === "d" ? 19 : root.tall ? (part.kind === "s" ? 11 : 13) : 14; bold: part.kind !== "s" } fontSizeMode: root.tall && part.kind === "s" ? Text.HorizontalFit : Text.FixedSize; minimumPixelSize: 8
                    color: part.p.tint ?? (part.kind === "s" ? root.soft : root.front); text: part.words ? part.p.v : ""
                }
                // Words on their side, read downwards.
                TextMetrics { id: side; text: part.kind === "r" ? part.p.v : ""; font { family: part.p.soft ? Theme.mono : Theme.display; bold: !part.p.soft; pixelSize: part.p.soft ? 12 : 16 } }
                Loader {
                    active: part.kind === "r"; anchors.centerIn: parent
                    sourceComponent: Label { rotation: 90; width: part.height; horizontalAlignment: Text.AlignHCenter; role: part.p.soft ? "mono" : "display"; font { pixelSize: part.p.soft ? 12 : 16; bold: !part.p.soft } color: part.p.soft ? root.soft : root.front; text: part.p.v }
                }
                Loader { active: part.kind === "y"; anchors.fill: parent; sourceComponent: Flat { level: part.p.v; color: part.p.tint ?? root.front; empty: root.front === Theme.ink ? Theme.mix(Theme.signal, Theme.ink, 0.3) : Theme.dim } }
                Loader { active: part.kind === "g"; anchors.fill: parent; sourceComponent: Glyph { name: part.p.v || "close"; color: part.p.tint ? part.p.tint : part.p.dim ? Theme.dim : over.containsMouse ? Theme.acid : root.front } }
                Loader { active: part.kind === "b"; anchors.fill: parent; sourceComponent: SegmentBar { value: part.p.v; count: part.p.n ?? 8; spacing: 1; color: part.p.tint ?? root.front; empty: root.front === Theme.ink ? Theme.mix(Theme.signal, Theme.ink, 0.3) : Theme.dim } }
                Loader { active: part.kind === "h"; anchors.fill: parent; sourceComponent: History { values: part.p.v; color: root.front } }
                Loader {
                    active: part.kind === "c"; anchors.fill: parent
                    sourceComponent: Rectangle {
                        color: Theme.dim; clip: true
                        Component.onCompleted: Media.coverUsers++
                        Component.onDestruction: Media.coverUsers--
                        Image { anchors.fill: parent; fillMode: Image.PreserveAspectCrop; source: part.p.v; sourceSize.width: 96; asynchronous: true }
                        Glyph { visible: part.p.v === ""; anchors.centerIn: parent; width: 14; height: 14; name: "music"; color: Theme.quiet }
                    }
                }
                MouseArea { id: over; anchors { fill: parent; margins: -4 } enabled: part.p.run !== undefined; visible: enabled; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: part.p.run() }
            }
        }
    }
}
