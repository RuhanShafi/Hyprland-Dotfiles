import QtQuick
import Quickshell.Hyprland
import qs.theme
import qs.config
import qs.services

// A widget as it really looks now, wide or tall, for the settings. Nothing in it can be clicked.
Item {
    id: root
    property string name
    property string look: ""           // the one it has, unless another is asked for
    property bool tall: false
    property bool far: false
    property var screen: null
    readonly property var item: loader.item
    // Not there now, such as the music when nothing plays.
    readonly property bool empty: !(item?.available ?? false)
    readonly property real long: item?.long ?? 40
    implicitWidth: tall ? 48 : long; implicitHeight: tall ? long : 30
    QtObject {
        id: pretend
        readonly property bool horizontal: !root.tall
        readonly property bool far: root.far
        readonly property string side: root.tall ? "rail" : "top"
        readonly property bool tight: false
        readonly property bool pointed: true
        readonly property int railWidth: root.tall ? 48 : 0
        readonly property var screen: root.screen
        readonly property var monitor: root.screen ? Hyprland.monitorFor(root.screen) : null
    }
    Loader {
        id: loader
        anchors.fill: parent
        Component.onCompleted: setSource(Registry.about(root.name).file, { moduleId: root.name, bar: pretend, preview: true })
        onLoaded: item.look = Qt.binding(() => root.look || (Widgets.get(root.name, "look", root.screen?.name) ?? ""))
    }
}
