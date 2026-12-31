import QtQuick
import qs.theme
import qs.config
import qs.components
import qs.services as S

// The chosen thing, large, with what can be done with it. Pictures are never altered.
Item {
    id: root
    property real tallest: 480
    readonly property var about: S.Clipboard.item
    readonly property string kind: about ? S.Clipboard.kind(about) : ""
    readonly property bool lined: kind === "code"
    readonly property real wanted: kind === "image" ? Math.max(200, Math.min(tallest, about.height, width * about.height / about.width))
        : kind === "pictures" ? (about.pictures.length > 2 ? tallest : 260) : kind === "colour" || kind === "secret" ? 240 : Math.max(140, Math.min(tallest, page.contentHeight))
    property real tall: wanted
    Behavior on tall { enabled: Config.motion.enabled; NumberAnimation { duration: Theme.enter; easing.type: Easing.OutCubic } }
    height: tall + 206

    Rectangle { x: -5; y: -5; width: parent.width + 10; height: root.tall + 10; color: Theme.acid }
    Item {
        width: parent.width; height: root.tall; clip: true
        Rectangle { anchors.fill: parent; color: root.kind === "colour" ? S.Clipboard.colour(root.about) : ["image", "pictures", "secret"].includes(root.kind) ? Theme.ink : Theme.bone }
        Image {
            visible: root.kind === "image"; anchors.centerIn: parent
            // Never larger than it really is.
            width: Math.min(parent.width, root.about?.width || 1); height: Math.min(root.wanted, root.about?.height || 1)
            source: root.kind === "image" ? S.Clipboard.file(root.about) : ""; sourceSize.width: Math.min(1520, root.about?.width || 1520); fillMode: Image.PreserveAspectFit; asynchronous: true; autoTransform: true; mipmap: true
        }
        Pictures { visible: root.kind === "pictures"; anchors.fill: parent; list: visible ? root.about.pictures : [] }
        Glyph { visible: root.kind === "secret"; anchors.centerIn: parent; width: 96; height: 96; name: "lock" }
        Flickable {
            id: page
            visible: ["text", "code", "link", "files"].includes(root.kind); anchors.fill: parent
            contentHeight: body.height + 56; boundsBehavior: Flickable.StopAtBounds
            readonly property string text: visible ? root.about.text.replace(/\t/g, "    ").replace(/^\n+|\s+$/g, "") : ""
            onTextChanged: contentY = 0
            Label {
                visible: root.lined; x: 20; y: 28; width: 34; horizontalAlignment: Text.AlignRight; elide: Text.ElideNone
                font.pixelSize: 15; lineHeightMode: Text.FixedHeight; lineHeight: 26; color: Theme.steel
                text: root.lined ? page.text.split("\n").map((_, i) => i + 1).join("\n") : ""
            }
            Label {
                id: body
                x: root.lined ? 74 : 32; y: 28; width: page.width - x - 28; elide: Text.ElideNone; wrapMode: root.lined ? Text.NoWrap : Text.Wrap
                font { pixelSize: root.lined ? 15 : 19; underline: root.kind === "link" } lineHeightMode: Text.FixedHeight; lineHeight: root.lined ? 26 : 30
                text: page.text; color: Theme.ink
            }
        }
    }
    Block {
        x: -5; y: root.tall; width: parent.width + 10; height: 206; bottomRight: 44; color: Theme.acid
        Build {
            id: told
            anchors.fill: parent; cell: 6; from: Qt.vector2d(0, -1); enter: 220
            Connections { target: S.Clipboard; function onCurrentChanged() { if (S.Clipboard.open) told.again(); } }
            Label { x: 32; y: 18; role: "display"; font.pixelSize: 58; text: root.about ? S.Clipboard.title(root.about) : ""; color: Theme.ink }
            Label {
                anchors { right: parent.right; rightMargin: 32 } y: 24; width: 420; horizontalAlignment: Text.AlignRight; font.pixelSize: 16; lineHeight: 1.3; color: Theme.ink
                text: {
                    if (!root.about) return "";
                    const c = S.Clipboard, from = root.about.app ? "From " + S.Apps.brief(S.Apps.title(root.about.app)) + ", " : "";
                    const last = c.problem || (c.target === "" ? "No window to paste into" : c.pastes(root.about));
                    const first = root.about.kind === "secret" ? "On the clipboard now" : from + (c.ago(root.about.when) === "Just now" ? "just now" : c.ago(root.about.when) + " ago");
                    return [last, first.charAt(0).toUpperCase() + first.slice(1), c.details(root.about)].join("\n");
                }
            }
        }
        Row {
            x: 32; y: 124; spacing: 10
            Repeater {
                model: S.Clipboard.actions(root.about)
                Action {
                    required property string modelData
                    required property int index
                    text: modelData; chosen: index === S.Clipboard.act
                    onHovered: if (!chosen) S.Clipboard.act = index
                    onClicked: S.Clipboard.run(root.about, modelData)
                }
            }
        }
    }
}
