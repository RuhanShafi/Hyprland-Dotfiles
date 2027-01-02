import QtQuick
import qs.theme
import qs.services

// A button. With `icon` and `text` side by side, or the icon on top when `stacked`.
Rectangle {
    id: root
    property string text: ""
    property string icon: ""
    property bool stacked: false
    property bool selected: false
    property bool danger: false
    property bool bare: false          // draws only the background, for buttons with their own content
    property color base: Theme.tile
    property int size: 14
    property bool busy: false
    signal pressed()
    readonly property alias hovered: over.containsMouse
    readonly property bool lit: enabled && hovered
    readonly property color front: !enabled ? Theme.quiet : lit || selected ? Theme.ink : danger ? Theme.signal : Theme.on(base)
    readonly property color soft: front === Theme.ink ? Theme.mix(Theme.ink, color, 0.25) : Theme.quiet
    default property alias content: inside.data

    implicitWidth: row.width + 28; implicitHeight: 34
    color: !enabled ? Theme.panel : lit ? (danger ? Theme.signal : Theme.bone) : selected ? Theme.acid : base
    activeFocusOnTab: enabled
    function act() { if (enabled) root.pressed(); }
    Keys.onReturnPressed: act()
    Keys.onEnterPressed: act()
    Keys.onSpacePressed: act()

    Grid {
        id: row
        visible: !root.bare
        anchors.centerIn: parent
        // A second column would count even when empty, and push the first off centre.
        columns: root.stacked || root.icon === "" || root.text === "" ? 1 : 2; spacing: 8
        horizontalItemAlignment: Grid.AlignHCenter; verticalItemAlignment: Grid.AlignVCenter
        Glyph { visible: root.icon !== ""; width: root.stacked ? 22 : 18; height: width; name: root.icon || "close"; color: root.front }
        Label { visible: root.text !== ""; text: root.text; font { bold: true; pixelSize: root.size } color: root.front }
    }
    Rectangle { anchors { fill: parent; margins: -3 } visible: root.activeFocus && Popouts.keys; color: "transparent"; border { color: root.selected ? Theme.bone : Theme.acid; width: 2 } }
    MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; // A field that saves when you leave it does so before the button acts.
        onClicked: { const field = Window.activeFocusItem; if (field?.saves) field.focus = false; root.act(); }
    }
    Item { id: inside; anchors.fill: parent }
}
