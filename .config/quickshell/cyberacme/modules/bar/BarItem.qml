import QtQuick
import qs.theme
import qs.config
import qs.services

// What every bar item is built on. `bar` is the window it sits in.
Item {
    id: root
    required property string moduleId
    required property var bar
    readonly property bool far: bar.far ?? false // on the right, or at the bottom
    property bool available: true      // false removes the item and closes the gap
    property bool stretch: false       // takes the space nothing else needs
    property bool see: false           // leaves out the dark background, so the wallpaper shows
    property real place: 0             // where it starts along the bar
    property bool interactive: true
    property bool highlight: true      // light up under the pointer
    readonly property string popout: Registry.items[moduleId].popout
    readonly property bool open: popout !== "" && Popouts.isOpen(popout, bar.screen.name)
    readonly property alias hovered: mouse.containsMouse
    signal primary()
    signal secondary()
    signal scrolled(int by)

    implicitWidth: bar.railWidth ?? 0
    onPrimary: if (popout !== "") Popouts.toggle(popout, bar.screen.name, middle())
    function middle() { return bar.horizontal ? mapToItem(null, width / 2, 0).x : mapToItem(null, 0, height / 2).y; }
    Component.onCompleted: if (popout !== "") Popouts.items.push(root)
    Component.onDestruction: Popouts.items = Popouts.items.filter(i => i !== root)

    // Marks the item whose popout is open.
    Rectangle {
        z: 10; visible: root.open && root.popout !== "tray"; color: Theme.acid
        width: root.bar.horizontal ? parent.width : 4; height: root.bar.horizontal ? 3 : parent.height
        x: root.far && !root.bar.horizontal ? parent.width - width : 0; y: root.bar.horizontal && !root.far ? parent.height - height : 0
    }

    Rectangle { anchors.fill: parent; color: Theme.tile; visible: root.highlight && root.hovered; z: -1 }
    MouseArea {
        id: mouse
        anchors.fill: parent; z: -1
        enabled: root.interactive; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        property real turned: 0
        onClicked: event => event.button === Qt.RightButton ? root.secondary() : root.primary()
        // Touchpads send many small steps. One notch of a wheel is 120.
        onWheel: event => {
            turned += event.angleDelta.y;
            const steps = Math.trunc(turned / 120);
            if (steps !== 0) { turned -= steps * 120; root.scrolled(steps); }
        }
    }
}
