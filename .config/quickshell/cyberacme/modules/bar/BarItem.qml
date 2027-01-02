import QtQuick
import qs.theme
import qs.config
import qs.services

// What every bar item is built on. `bar` is the window it sits in. What is inside is the widget's own look; any other
// is drawn by Drawn.qml. What clicks do, and when it shows, comes from services/Widgets.qml.
Item {
    id: root
    required property string moduleId
    required property var bar
    readonly property bool far: bar.far ?? false // on the right, or at the bottom
    property bool preview: false       // only a picture of it, in the settings
    property string look: !preview && bar.short?.[moduleId] ? "icon" : Widgets.look(moduleId, bar.screen?.name ?? "")
    readonly property var about: Registry.about(moduleId)
    readonly property bool moved: about.native !== "" && (about.native === "top") !== bar.horizontal // on the other bar than its own drawing is for
    readonly property bool custom: Looks.drawn(moduleId, look, moved)
    readonly property int mood: Widgets.mood(moduleId)
    readonly property color tone: mood === 2 ? Theme.ink : mood === 1 ? Theme.accent : Looks.off(moduleId) ? Theme.quiet : Theme.bone
    property bool ownAlarm: false      // its own look shows by itself that something is wrong
    readonly property bool red: mood === 2 && (custom || !ownAlarm)
    property bool available: true      // false removes the item and closes the gap
    readonly property bool waits: !preview && !(bar.drawer ?? false) && Widgets.rests(moduleId, bar.screen?.name ?? "") // in the drawer for now
    readonly property bool there: available && !waits && (preview || open || Widgets.shows(moduleId, bar))
    property bool stretch: false       // takes the space nothing else needs
    property bool see: false           // leaves out the dark background, so the wallpaper shows
    property string extra: ""          // more words at the end of a look from Looks.qml
    property real place: 0             // where it starts along the bar
    property bool interactive: true
    property bool highlight: true      // light up under the pointer
    readonly property string popout: about.popout
    readonly property bool open: !preview && popout !== "" && Popouts.isOpen(popout, bar.screen?.name ?? "") && (popout !== "group" || Popouts.subject === moduleId)
    readonly property bool edited: !preview && Widgets.isEdited(moduleId)
    readonly property alias hovered: mouse.containsMouse
    // How much of the bar it takes.
    // The bar remembers how long it is in full, for when there is no room.
    function learn() { if (!preview && bar.learn && !bar.short?.[moduleId]) bar.learn(moduleId, there ? long : 0); }
    onLongChanged: learn()
    onThereChanged: learn()
    readonly property real long: custom ? (bar.horizontal ? drawn.implicitWidth : drawn.implicitHeight) : bar.horizontal ? implicitWidth : implicitHeight
    default property alias own: inside.data

    implicitWidth: bar.railWidth ?? 0
    // Along the bar. In an open group, where the group is.
    function middle() { return bar.spot !== undefined ? bar.spot : bar.horizontal ? mapToItem(null, width / 2, 0).x : mapToItem(null, 0, height / 2).y; }
    Component.onCompleted: { if (preview) return; learn(); Widgets.items = [...Widgets.items, root]; if (popout !== "") Popouts.items.push(root); }
    Component.onDestruction: {
        if (preview) return;
        Widgets.items = Widgets.items.filter(i => i !== root); Popouts.items = Popouts.items.filter(i => i !== root);
        if (Widgets.under === root) Widgets.under = null;
    }

    // Marks the item whose popout is open.
    Rectangle {
        z: 10; visible: root.open || root.edited; color: Theme.acid
        width: root.bar.horizontal ? parent.width : 4; height: root.bar.horizontal ? 3 : parent.height
        x: root.far && !root.bar.horizontal ? parent.width - width : 0; y: root.bar.horizontal && !root.far ? parent.height - height : 0
    }
    // While one is being edited, the others stand back.
    Rectangle { z: 11; anchors.fill: parent; color: Theme.ink; opacity: 0.62; visible: !root.preview && Popouts.current === "edit" && !root.edited }

    Rectangle { anchors.fill: parent; color: root.red ? Theme.signal : Theme.tile; visible: root.red || (root.hovered && (root.highlight || root.custom)); z: -1 }
    Item { id: inside; anchors.fill: parent; visible: !root.custom; enabled: !root.preview }
    Loader { id: drawn; anchors.centerIn: parent; active: root.custom; enabled: !root.preview; sourceComponent: Drawn { name: root.moduleId; look: root.look; moved: root.moved; tall: !root.bar.horizontal; front: root.tone; extra: root.extra } }

    HoverHandler { enabled: !root.preview; onHoveredChanged: if (hovered) Widgets.under = root; else if (Widgets.under === root) Widgets.under = null }
    MouseArea {
        id: mouse
        anchors.fill: parent; z: -1
        enabled: root.interactive && !root.preview; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        property real turned: 0
        onClicked: event => Widgets.click(root, event.button === Qt.RightButton ? "right" : event.button === Qt.MiddleButton ? "middle" : "left")
        // Touchpads send many small steps. One notch of a wheel is 120.
        onWheel: event => {
            turned += event.angleDelta.y;
            const steps = Math.trunc(turned / 120);
            if (steps !== 0) { turned -= steps * 120; Widgets.scroll(root, steps); }
        }
    }
}
