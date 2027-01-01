import QtQuick
import Quickshell
import qs.theme
import qs.config
import qs.components
import qs.modules.lock
import qs.services as S

// The lock screen, small, with the current settings and this screen's bars. fall(), type(), refuse() and
// rise() play what really happens then.
Item {
    id: root
    property int picture: 0
    readonly property var glance: S.Agenda.glance
    readonly property real k: width / 1920
    height: width * 9 / 16; clip: true
    SystemClock { id: clock; precision: SystemClock.Minutes }
    readonly property string on: S.Settings.output?.name ?? ""
    property string phase: "here"
    property bool playable: false      // only the Lock page needs a desktop ready
    property int typed: 0
    property bool wrong: false
    function fall() { typed = 0; wrong = false; away.stop(); phase = "waiting"; phase = "falling"; here.restart(); }
    function type() { if (phase !== "here") return; wrong = false; typed = typed % 12 + 1; stage.kick(frame.px(frame.passAt + 92 + typed * 30, 0)); }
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
        Image { anchors.fill: parent; source: layered.active ? S.Settings.shot(root.picture + 1, true) : ""; fillMode: Image.PreserveAspectCrop; asynchronous: true }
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
        source: S.Settings.shot(root.picture, true); keep: true
        bars: Qt.vector4d(S.Sides.left(root.on), S.Sides.top(root.on), S.Sides.right(root.on), S.Sides.bottom(root.on))
        frame: frame; song: Config.lock.music
        Frame {
            id: frame
            anchors.fill: parent
            output: root.on; places: S.Sides.spots; scaled: 1080 / S.Settings.tall
            count: Config.lock.notices ? String(S.Notifications.count) : "0"; dated: plans.height; song: Config.lock.music
        }
        Title { x: frame.far ? 1804 - width : 116; y: 20; font.pixelSize: 360; text: Qt.formatDateTime(clock.date, "HH") }
        Title { x: frame.far ? 60 : 1860 - width; y: 580; font.pixelSize: 360; text: Qt.formatDateTime(clock.date, "mm") }
        Column {
            id: plans
            x: frame.px(1552, width); y: 40; width: 316; spacing: 10
            Title { font.pixelSize: 40; text: Qt.formatDateTime(clock.date, "d MMMM") }
            Repeater { model: root.glance.today; Label { required property var modelData; width: 316; font.pixelSize: 26; color: S.Agenda.over(modelData) ? Theme.steel : Theme.bone; text: (modelData.allDay ? "All day" : S.Agenda.time(modelData.start)) + (S.Agenda.named ? " " + modelData.title : "") } }
            Label { visible: root.glance.next !== null; width: 316; font.pixelSize: 26; color: Theme.steel; text: root.glance.next ? "Next " + S.Agenda.when(root.glance.next) : "" }
            Label { visible: root.glance.next !== null && S.Agenda.named; width: 316; font.pixelSize: 26; text: root.glance.next?.title ?? "" }
        }
        Block { x: frame.px(660, width); y: 990; width: 600; height: 68; color: Theme.bone; topRight: 24; flipX: frame.far
            Rectangle { x: frame.far ? 532 : 0; width: 68; height: 68; color: root.wrong ? Theme.signal : Theme.acid }
            Row { x: frame.far ? 34 : 92; anchors.verticalCenter: parent.verticalCenter; spacing: 12; Repeater { model: root.typed; Rectangle { width: 18; height: 18; color: Theme.ink } } }
        }
        Grid { x: frame.px(92, 520); y: 912; rows: 7; flow: Grid.TopToBottom; spacing: 5; Repeater { model: 259; Rectangle { required property int index; width: 9; height: 12; color: index * 7919 % 11 < 4 ? Theme.steel : "#23272B" } } }
        Item { visible: Config.lock.music; x: frame.px(1376, 520); y: 1024; Rectangle { width: 44; height: 44; color: Theme.music } Label { x: 58; y: 4; width: 440; font { bold: true; pixelSize: 26 } text: S.Media.present ? S.Media.title : "Nothing playing" } }
    }
}
