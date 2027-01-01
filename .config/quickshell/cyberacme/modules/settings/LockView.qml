import QtQuick
import qs.theme
import qs.config
import qs.components
import qs.modules.lock
import qs.services as S

// The lock screen, small, as it is on this screen, without the Lock service. fall(), type(), refuse() and
// rise() play what really happens then.
Item {
    id: root
    readonly property real k: width / 1920
    height: width * 9 / 16; clip: true
    readonly property string on: S.Settings.output?.name ?? ""
    property string phase: "here"
    property bool playable: false      // only the Lock page needs a desktop ready
    property int typed: 0
    property bool wrong: false
    function fall() { typed = 0; wrong = false; away.stop(); phase = "waiting"; phase = "falling"; here.restart(); }
    function type() { if (phase !== "here") return; wrong = false; typed = typed % 12 + 1; stage.kick(face.slot.end); }
    function refuse() { if (phase !== "here") return; typed = 0; wrong = true; stage.refuse(); calm.restart(); }
    function rise() { if (phase === "rising") return; here.stop(); wrong = false; phase = "rising"; away.restart(); }
    Timer { id: here; interval: stage.away + 900 * stage.pace; onTriggered: root.phase = "here" }
    Timer { id: calm; interval: 1600; onTriggered: root.wrong = false }
    // Stays unlocked for a moment, then it is as before.
    Timer { id: away; interval: stage.back + 1100; onTriggered: { root.typed = 0; root.fall(); } }

    // A desktop to take apart, with the bars where they are.
    Item {
        id: desk
        width: 1920; height: 1080; visible: false
        layer.enabled: root.playable
        Image { anchors.fill: parent; source: layered.active ? S.Settings.shot(1, true) : ""; fillMode: Image.PreserveAspectCrop; asynchronous: true }
        Loader {
            id: layered
            active: root.playable; anchors.fill: parent
            sourceComponent: Item {
                Repeater { model: 2; Rectangle { required property int index; x: 60 + index * 905; y: 50; width: 885; height: 980; color: Theme.mix(Theme.panel, Theme.ink, 0.4); border { width: 3; color: index ? Theme.acid : Theme.steel } Repeater { model: 14; Rectangle { required property int index; x: 40; y: 50 + index * 62; width: 240 + index * 7919 % 500; height: 22; color: index % 4 ? Theme.dim : Theme.accent } } } }
                Rectangle { y: S.Sides.of(root.on, "top") === "bottom" ? 1080 - height : 0; width: 1920; height: S.Sides.size(root.on, "top"); color: Theme.ink }
                Rectangle { x: S.Sides.of(root.on, "rail") === "right" ? 1920 - width : 0; width: S.Sides.size(root.on, "rail"); height: 1080; color: Theme.ink }
            }
        }
    }
    Stage {
        id: stage
        width: 1920; height: 1080; scale: root.k; transformOrigin: Item.TopLeft
        phase: root.phase; wrong: root.wrong; still: root.playable ? desk : null
        source: S.Standby.source || S.Settings.shot(0, true); keep: true; accent: S.Standby.accent
        bars: Qt.vector4d(S.Sides.left(root.on), S.Sides.top(root.on), S.Sides.right(root.on), S.Sides.bottom(root.on))
        floors: face.places.floors
        Face { id: face; anchors.fill: parent; output: root.on; from: S.Standby; scaled: 1080 / S.Settings.tall; gate: Component { Gate { turned: face.places.far; typed: root.typed; wrong: root.wrong } } }
    }
}
