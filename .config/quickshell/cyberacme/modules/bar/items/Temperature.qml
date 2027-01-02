import QtQuick
import qs.theme
import qs.components
import qs.services
import qs.config
import qs.modules.bar

// Turns orange when the processor is too hot.
BarItem {
    id: root
    available: !isNaN(SystemStats.degrees)
    implicitWidth: 76
    Glyph { x: 6; anchors.verticalCenter: parent.verticalCenter; width: 18; height: 18; name: "temperature"; color: root.tone }
    Label {
        anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
        font { bold: true; pixelSize: 14 }
        readonly property bool other: Widgets.get("temperature", "unit") === "f"
        text: Widgets.degrees(SystemStats.degrees, other ? "f" : "c") + (other ? "F" : "C"); color: root.tone
    }
}
