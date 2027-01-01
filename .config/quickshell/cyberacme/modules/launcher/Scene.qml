import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.theme
import qs.components
import qs.services as S

// Always 16:9: a wallpaper for each option, the chosen window live, or the chosen picture file, whole.
Item {
    id: root
    height: width * 9 / 16
    readonly property var about: S.Launcher.item
    readonly property string kind: about?.kind ?? ""
    readonly property string shot: kind === "file" && about.symbol === "app-picture" ? S.Clipboard.address(about.path) : ""
    readonly property var window: kind === "window" ? about.window.wayland : null
    // What it shows. It builds again whenever that changes.
    readonly property string what: shot || (window ? about.key : kind === "file" || kind === "folder" || kind === "up" ? about.symbol : "")
    property string seen: ""
    onWhatChanged: settle.restart()
    // The wallpaper follows the choice. While a key is held down it waits until you stop.
    readonly property string key: about?.key ?? ""
    property string paper
    Component.onCompleted: paper = S.Launcher.pictureFor(about)
    property var soon: []              // the ones beside it, loaded ahead
    onKeyChanged: if (key !== "") rest.restart()
    Timer { id: rest; interval: 90; onTriggered: if (S.Launcher.open && root.window === null) root.paper = S.Launcher.pictureFor(root.about) }
    Timer {
        interval: 60; running: S.Launcher.open && !rest.running && view.ready; onTriggered: {
            const l = S.Launcher;
            root.soon = [1, -1, 2].map(by => l.list[l.chosen + by]).filter(t => t && t.kind !== "window").map(t => l.pictureFor(t));
        }
    }
    // Loaded exactly as Picture does, or it would not be shared.
    Repeater { model: ScriptModel { values: root.soon } Image { required property string modelData; visible: false; source: modelData; sourceSize: view.detail; fillMode: Image.PreserveAspectCrop; mipmap: true; asynchronous: true } }
    Timer { id: settle; interval: 60; onTriggered: { if (root.what === root.seen) return; root.seen = root.what; if (S.Launcher.open) page.again(); } }

    Rectangle { anchors.fill: parent; color: Theme.ink }
    Build {
        id: page
        anchors.fill: parent; cell: 8; from: Qt.vector2d(0, -1); enter: 300
        Picture { id: view; keep: true; detail: Qt.size(1140, 641); visible: root.window === null && !(root.shot !== "" && photo.status === Image.Ready); anchors.fill: parent; source: root.paper; live: 0.07; cell: 6; enter: 340 }
        Rectangle { anchors.fill: parent; visible: root.window !== null || (root.shot !== "" && photo.status === Image.Ready); color: Theme.ink }
        Image { id: photo; anchors.fill: parent; source: root.shot; sourceSize: Qt.size(1520, 855); fillMode: Image.PreserveAspectFit; asynchronous: true; autoTransform: true; mipmap: true }
        ScreencopyView { id: film; anchors.centerIn: parent; constraintSize: Qt.size(root.width, root.height); captureSource: S.Closing.views.includes(root.window) ? null : root.window }
        // Not `live`, which asks for every frame: see services/Closing.qml.
        Timer { interval: 66; repeat: true; running: S.Launcher.open && film.hasContent; onTriggered: film.captureFrame() }
        Rectangle { visible: root.shot === "" && root.what !== "" && root.window === null; anchors.centerIn: parent; width: 176; height: 176; color: Theme.ink; Glyph { anchors.centerIn: parent; width: 96; height: 96; name: root.about?.symbol || "app-files" } }
    }
}
