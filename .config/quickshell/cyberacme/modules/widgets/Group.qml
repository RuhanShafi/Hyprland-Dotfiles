import QtQuick
import Quickshell
import qs.theme
import qs.components
import qs.services

// The settings of one part of a widget under a heading. Gone when it has none.
Column {
    id: root
    property string widget
    property string part: ""
    property string title
    readonly property var keys: Widgets.list(widget, part)
    visible: keys.length > 0
    width: parent?.width ?? 0
    Label { height: 30; verticalAlignment: Text.AlignVCenter; role: "display"; font.pixelSize: 19; text: root.title; visible: text !== "" }
    Repeater { model: ScriptModel { values: root.keys.map(k => root.widget + " " + k) } Setting { required property string modelData; widget: modelData.split(" ")[0]; key: modelData.split(" ")[1] } }
}
