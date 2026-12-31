import QtQuick
import qs.theme

// One of a few options, with a name and a line about it.
Press {
    id: root
    property string title: ""
    property string detail: ""
    property string app: ""            // shows this app's symbol instead of `icon`
    readonly property int start: icon !== "" || app !== "" ? 48 : 14
    bare: true
    implicitHeight: 66
    Loader {
        x: 14; anchors.verticalCenter: parent.verticalCenter; width: 24; height: 24
        active: root.start > 14
        sourceComponent: root.app !== "" ? symbol : glyph
        Component { id: glyph; Glyph { name: root.icon; color: root.front } }
        Component { id: symbol; AppGlyph { app: root.app; color: root.front } }
    }
    Column {
        x: root.start; width: root.width - x - 10; spacing: 5
        anchors.verticalCenter: parent.verticalCenter
        Label { width: parent.width; role: "display"; font.pixelSize: 15; text: root.title; color: root.front }
        Label { width: parent.width; visible: text !== ""; font.pixelSize: 13; text: root.detail; color: root.soft }
    }
}
