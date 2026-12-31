import QtQuick
import qs.theme
import qs.components
import qs.services as S

// One copied thing on the wall. Pictures are shown plain, whole and in their own colours.
Item {
    id: root
    required property string modelData // its id
    property var place: null           // { x, y, height, index, rows } worked out by the page
    property var about: null           // kept while it goes, when it is no longer in the list
    readonly property var latest: S.Clipboard.list.find(i => i.id === modelData) ?? null
    onLatestChanged: if (latest) about = latest
    Component.onCompleted: if (latest) about = latest
    readonly property bool on: S.Clipboard.current === modelData
    readonly property string kind: about ? S.Clipboard.kind(about) : "text"
    readonly property bool image: kind === "image"
    readonly property color front: on ? Theme.ink : Theme.bone
    readonly property color soft: on ? Theme.ink : Theme.mix(Theme.quiet, Theme.bone, 0.4)
    z: on ? 1 : 0

    Rectangle { anchors { fill: parent; margins: root.on ? -5 : 0 } color: root.on ? Theme.acid : Theme.mix(Theme.panel, Theme.ink, 0.25) }
    Rectangle {
        visible: root.image; width: parent.width; height: parent.height - 34; color: Theme.ink
        Image { anchors.fill: parent; source: root.image && root.about ? S.Clipboard.file(root.about) : ""; sourceSize.width: 712; autoTransform: true; fillMode: Image.PreserveAspectFit; asynchronous: true; mipmap: true }
    }
    Rectangle {
        visible: root.kind === "pictures"; width: parent.width; height: parent.height - 34; color: Theme.ink
        Pictures { anchors.fill: parent; list: root.kind === "pictures" ? root.about.pictures : [] }
    }
    Rectangle { visible: root.kind === "colour"; x: 14; y: 14; width: 72; height: 68; color: visible ? S.Clipboard.colour(root.about) : "transparent" }
    Glyph { visible: root.kind === "secret"; x: 16; y: 18; width: 24; height: 24; name: "lock"; color: root.front }
    Label {
        id: words
        readonly property bool head: root.kind === "colour" || root.kind === "secret"
        visible: !root.image && root.kind !== "pictures"; clip: true
        x: root.kind === "colour" ? 102 : root.kind === "secret" ? 52 : 16; y: root.kind === "colour" ? 36 : 14; width: parent.width - x - 14
        role: head ? "display" : "mono"; font { pixelSize: head ? 21 : root.kind === "code" ? 12 : 15; underline: root.kind === "link" }
        lineHeightMode: head ? Text.ProportionalHeight : Text.FixedHeight; lineHeight: head ? 1 : root.kind === "code" ? 18 : 22
        wrapMode: root.kind === "code" ? Text.NoWrap : Text.Wrap; maximumLineCount: root.place?.rows ?? 4
        text: !root.about ? "" : root.kind === "files" ? S.Clipboard.names(root.about).join("\n") : root.kind === "code" ? root.about.text.replace(/\t/g, "  ").replace(/^\n+/, "") : root.about.text.trim().replace(/^https?:\/\/(www\.)?(?=\S+$)/i, "")
        color: root.front
    }
    AppGlyph { visible: (root.about?.app ?? "") !== ""; x: 16; anchors { bottom: parent.bottom; bottomMargin: 8 } width: 18; height: 18; app: root.about?.app || "?"; color: root.soft; arrive: false }
    Label { x: (root.about?.app ?? "") !== "" ? 44 : 16; anchors { bottom: parent.bottom; bottomMargin: 9 } width: root.width - x - 44; font.pixelSize: 13; text: root.about ? S.Clipboard.ago(root.about.when) + (root.about.pinned ? ", pinned" : "") + (root.about.kind === "files" && root.kind !== "files" ? ", " + (root.about.lines > 1 ? root.about.lines + " files" : S.Clipboard.names(root.about)[0]) : "") : ""; color: root.soft }
    Rectangle {
        visible: S.Clipboard.find === "" && (root.place?.index ?? 9) < 9
        anchors { right: parent.right; bottom: parent.bottom } width: 34; height: 34; color: root.on ? Theme.ink : Theme.bone
        Label { anchors.centerIn: parent; role: "display"; font.pixelSize: 18; text: (root.place?.index ?? 0) + 1; color: root.on ? Theme.acid : Theme.ink }
    }
}
