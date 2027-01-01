import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.theme
import qs.components
import qs.services

// One locked screen: the typing, and Stage with what this screen shows.
WlSessionLockSurface {
    id: root
    color: Theme.ink
    readonly property var still: Lock.stills[screen?.name ?? ""] ?? null
    readonly property string on: screen?.name ?? ""

    TextInput {
        id: input
        focus: true; opacity: 0; width: 1; height: 1
        echoMode: TextInput.NoEcho; maximumLength: 512
        enabled: Lock.phase !== "rising"
        // Enter while it is still checking waits for the answer.
        onTextEdited: if (Lock.state !== "checking") Lock.type(text)
        onAccepted: Lock.submit()
        Keys.onEscapePressed: { text = ""; Lock.type(""); }
        Keys.onPressed: event => {
            if (Lock.state === "checking" && ![Qt.Key_Return, Qt.Key_Enter].includes(event.key)) event.accepted = true;
            else if (event.key === Qt.Key_U && event.modifiers & Qt.ControlModifier) { text = ""; Lock.type(""); event.accepted = true; }
        }
        Connections { target: Lock; function onTypedChanged() { if (input.text !== Lock.typed) input.text = Lock.typed; } }
        Component.onCompleted: { text = Lock.typed; forceActiveFocus(); }
    }

    Image { id: image; visible: false; asynchronous: false; cache: false; source: root.still?.url ?? "" }
    Stage {
        id: stage
        anchors.fill: parent
        phase: Lock.phase; quick: Lock.quick; wrong: Lock.state === "wrong"
        source: Lock.source; accent: Lock.accent
        still: image.status === Image.Ready ? image : null
        bars: Qt.vector4d(Sides.left(root.on), Sides.top(root.on), Sides.right(root.on), Sides.bottom(root.on))
        floors: face.places.floors
        onFailed: Lock.missing()
        Face { id: face; anchors.fill: parent; output: root.on; from: Lock; gate: Component { Password { turned: face.places.far } } }
    }
    Connections {
        target: Lock
        function onKicked() { stage.kick(face.slot.end); }
        function onRefused() { stage.refuse(); }
    }
}
