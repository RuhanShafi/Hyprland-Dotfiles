import QtQuick
import qs.theme
import qs.components
import qs.services as S

// A setting that is on or off, a level, or one of a few. services/Settings.qml says which.
Line {
    id: root
    property real span: 0.46           // how much of the row the level takes
    property real room: 88             // for the number after it
    Loader {
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        sourceComponent: ({ flip: flip, slide: slide, pick: pick })[root.entry.kind] ?? null
    }
    Component { id: flip; Switch { on: root.value; onToggled: on => root.set(on) } }
    Component { id: slide; Level { path: root.path; width: root.width * root.span + root.room; room: root.room } }
    Component {
        id: pick
        Row {
            spacing: 4
            Repeater {
                model: root.entry.options
                Press { required property var modelData; height: 36; size: 13; text: modelData[0]; selected: modelData[1] === root.value; onPressed: root.set(modelData[1]) }
            }
        }
    }
}
