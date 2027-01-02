import QtQuick
import qs.theme

// The last line of a popout: opens the full app.
Press {
    id: root
    base: "transparent"
    bare: true
    property int inset: 27
    implicitHeight: 48
    Label { x: root.inset; width: root.width - x - 48; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 11; anchors.verticalCenter: parent.verticalCenter; font.bold: true; text: root.text; color: root.front }
    Glyph { anchors { right: parent.right; rightMargin: 24; verticalCenter: parent.verticalCenter } width: 18; height: 18; name: "chevron-right"; color: root.front }
}
