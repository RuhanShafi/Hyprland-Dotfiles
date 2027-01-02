import QtQuick
import qs.theme
import qs.config
import qs.components
import qs.services

// One setting of a widget: a name, and what changes it, underneath when there is no room beside. services/Widgets.qml says which.
// A green square means it was changed, and a click on the square puts it back.
Item {
    id: root
    property string widget
    property string key
    readonly property var about: Widgets.def(widget, key)
    readonly property string kind: about?.kind ?? ""
    readonly property string note: widget === "clock" && key === "place" && Elsewhere.lost && Elsewhere.wanted ? "No such place. Try the nearest big city" : about?.note ?? ""
    readonly property var value: Widgets.get(widget, key)
    readonly property real spare: width - Math.max(name.implicitWidth, more.visible ? more.implicitWidth : 0) - 20
    readonly property bool below: kind === "sign" || (control.item?.implicitWidth ?? 0) > spare
    readonly property real tall: note ? 58 : 48
    width: parent?.width ?? 0; height: !below ? tall : tall + Math.max(34, control.height)
    Rectangle { y: parent.height - 1; width: parent.width; height: 1; color: Theme.line }
    Rectangle {
        visible: root.about !== null && Widgets.changed(root.widget, root.key); x: -16; y: name.y + 5; width: 9; height: 9; color: back.containsMouse ? Theme.bone : Theme.acid
        MouseArea { id: back; anchors { fill: parent; margins: -8 } hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Widgets.reset(root.widget, root.key) }
    }
    Label { id: name; y: root.note ? 10 : 14; role: "display"; font.pixelSize: 16; elide: Text.ElideNone; text: root.about?.name ?? "" }
    Label { id: more; visible: root.note !== ""; y: 33; font.pixelSize: 12; elide: Text.ElideNone; color: Theme.mix(Theme.quiet, Theme.bone, 0.3); text: root.note }
    Loader {
        id: control
        x: root.below ? 0 : root.width - width; y: root.below ? root.tall - 8 : Math.round((root.tall - height) / 2)
        sourceComponent: root.kind === "flip" ? flip : root.kind === "pick" ? pick : root.kind === "words" ? words : root.kind === "sign" ? sign : null
    }
    // A symbol, out of those that suit a reading.
    Component {
        id: sign
        Grid {
            columns: Math.floor((root.width + 4) / 44); spacing: 4
            readonly property var all: ["app-terminal", "download", "upload", "app-code", "wifi", "ethernet", "server", "storage", "temperature", "fan", "app-settings", "app-calendar", "bell", "chat", "app-document", "app-files", "app-music", "app-game", "app-web", "cloud", "sun", "battery", "power-mode", "lock", "monitor", "camera", "keyboard", "headphones", "hazard", "add"]
            Repeater { model: parent.all; Press { required property string modelData; width: 40; height: 34; icon: modelData; selected: modelData === root.value; onPressed: Widgets.set(root.widget, root.key, modelData) } }
        }
    }
    Component { id: flip; Switch { on: root.value === true; onToggled: on => Widgets.set(root.widget, root.key, on) } }
    Component {
        id: pick
        Row {
            spacing: 4
            Repeater { model: root.about?.options ?? []; Press { required property var modelData; height: 32; size: 13; implicitWidth: Math.max(40, label.advanceWidth + 24); text: modelData[0]; selected: modelData[1] === root.value; onPressed: Widgets.set(root.widget, root.key, modelData[1]); TextMetrics { id: label; text: modelData[0]; font { family: Theme.mono; bold: true; pixelSize: 13 } } } }
        }
    }
    Component {
        id: words
        Rectangle {
            implicitWidth: Math.min(300, root.width * 0.52); implicitHeight: 34; color: Theme.bone; border { width: 3; color: input.activeFocus ? Theme.acid : Theme.bone }
            Label { x: 12; anchors.verticalCenter: parent.verticalCenter; visible: input.text === "" && !input.activeFocus; font.pixelSize: 14; color: Theme.mix(Theme.ink, Theme.bone, 0.4); text: root.about?.hint ?? "" }
            TextInput {
                id: input
                readonly property string saves: root.key
                anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                verticalAlignment: TextInput.AlignVCenter; clip: true; maximumLength: 300; activeFocusOnTab: true; selectByMouse: true
                font { family: Theme.mono; pixelSize: 14; bold: true } color: Theme.ink; selectionColor: Theme.acid; selectedTextColor: Theme.ink
                text: root.value ?? ""
                function back() { text = Qt.binding(() => root.value ?? ""); }
                function keep() { Widgets.set(root.widget, root.key, text.trim()); back(); }
                onAccepted: { keep(); focus = false; }
                onActiveFocusChanged: if (!activeFocus && text !== root.value) keep()
                Keys.onEscapePressed: { back(); focus = false; }
                // The editor moves between its buttons with these.
                Keys.onLeftPressed: event => event.accepted = cursorPosition === 0
                Keys.onRightPressed: event => event.accepted = cursorPosition === length
            }
        }
    }
}
