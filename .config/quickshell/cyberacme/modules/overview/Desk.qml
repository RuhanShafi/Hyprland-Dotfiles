import QtQuick
import Quickshell
import qs.theme
import qs.components
import qs.services as S

// A workspace as it is on the screen, at half size: the wallpaper, the bars and its windows.
Item {
    id: root
    required property int place
    property bool live: false
    property bool plain: false         // windows as plain shapes with their symbols
    property var photo: null           // the screen as it was, for the workspace in use
    readonly property var windows: S.Overview.windows[place]
    readonly property var monitor: S.Overview.monitor
    width: 960; height: 540

    Rectangle { anchors.fill: parent; color: Theme.panel }
    Image { anchors.fill: parent; source: "file://" + S.Session.wall; asynchronous: true; cache: false; fillMode: Image.PreserveAspectCrop }
    readonly property string on: root.monitor?.name ?? ""
    Rectangle { y: S.Sides.bottom(root.on) > 0 ? 540 - height : 0; width: 960; height: S.Sides.size(root.on, "top") / 2; color: Theme.ink }
    Rectangle { x: S.Sides.right(root.on) > 0 ? 960 - width : 0; width: S.Sides.size(root.on, "rail") / 2; height: 540; color: Theme.ink }
    Repeater {
        model: ScriptModel { values: root.windows.slice().sort((p, q) => ((p.lastIpcObject?.floating ?? false) - (q.lastIpcObject?.floating ?? false)) || (q.lastIpcObject?.focusHistoryID ?? 0) - (p.lastIpcObject?.focusHistoryID ?? 0)) }
        Rectangle {
            id: pane
            required property var modelData
            readonly property var about: modelData.lastIpcObject
            readonly property real unit: 960 / Math.max(1, (root.monitor?.width ?? 1920) / (root.monitor?.scale ?? 1))
            x: ((about?.at?.[0] ?? 0) - (root.monitor?.x ?? 0)) * unit; y: ((about?.at?.[1] ?? 0) - (root.monitor?.y ?? 0)) * unit
            width: (about?.size?.[0] ?? 0) * unit; height: (about?.size?.[1] ?? 0) * unit
            color: Theme.ink
            Shown { anchors.fill: parent; window: pane.modelData; live: root.live }
            // In the stack, a plain shape with its symbol reads better than a dark window.
            Rectangle {
                anchors.fill: parent; visible: root.plain
                color: Qt.alpha(Theme.accent, 0.3); border { width: 10; color: Theme.bone }
                AppGlyph { anchors { right: parent.right; bottom: parent.bottom; margins: 40 } width: 110; height: 110; app: S.Overview.app(pane.modelData); arrive: false }
            }
        }
    }
    ShaderEffectSource { anchors.fill: parent; visible: root.photo !== null; sourceItem: root.photo }
}
