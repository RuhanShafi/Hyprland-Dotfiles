import QtQuick
import qs.theme
import qs.config
import qs.components
import qs.modules.settings
import qs.services as S

Item {
    id: root
    property string tab: S.Settings.aim.startsWith("idle.") ? "timing" : /^standby\.(screen|popups|moving)/.test(S.Settings.aim) ? "standby" : "effects"
    readonly property bool timing: tab === "timing"
    readonly property real tall: 992 + arrange.height
    property real start: 0             // how far down it opens
    signal go(real y)                  // the page scrolls there
    Component.onCompleted: {
        const aim = S.Settings.aim; S.Settings.aim = "";
        if (/\.(layout|sync)$|^focus\./.test(aim)) { arrange.which = aim === "lock.layout" ? "lock" : "standby"; start = arrange.y - 24; if (aim.startsWith("focus.")) arrange.many = ["timer"]; }
        S.Standby.prepare();
    }
    LockView { id: view; width: 800; playable: true }
    Rectangle { width: 800; height: 450; color: "transparent"; border { width: 3; color: Theme.bone } }
    Column {
        x: 848; y: -8; width: 612
        Option { path: "lock.slideshow"; name: "Slideshow" }
        Option { path: "lock.minutes" }
        Option { path: "lock.music" }
        Option { path: "lock.notices"; name: "Show how many wait"; note: "Notifications. The number, never what they say" }
        Option { path: "lock.events" }
        Line { name: "Lock before sleep"; note: "Always on, for safety"; Title { anchors { right: parent.right; verticalCenter: parent.verticalCenter } font.pixelSize: 22; text: "On"; color: Theme.acid } }
        Option { path: "lock.effects"; name: "Effects"; note: Config.motion.enabled ? "All of them at once" : "Motion is off, on the Motion page" }
    }
    Row {
        y: 474; spacing: 4
        Press { height: 42; text: "Effects"; selected: root.tab === "effects"; onPressed: root.tab = "effects" }
        Press { height: 42; text: "When it locks"; selected: root.timing; onPressed: root.tab = "timing" }
        Press { height: 42; text: "Standby"; selected: root.tab === "standby"; onPressed: root.tab = "standby" }
        Press { height: 42; text: "Arrange"; onPressed: root.go(arrange.y - 24) }
    }
    // The real thing, on the small screen above.
    Row {
        anchors.right: parent.right; y: 474; spacing: 4; visible: root.tab === "effects" && effects.enabled
        Small { height: 42; verticalAlignment: Text.AlignVCenter; rightPadding: 12; text: "Try it up there" }
        Press { height: 42; text: "Lock"; onPressed: view.fall() }
        Press { height: 42; text: "Type"; onPressed: view.type() }
        Press { height: 42; text: "Wrong password"; onPressed: view.refuse() }
        Press { height: 42; text: "Unlock"; onPressed: view.rise() }
    }
    Item {
        id: effects
        y: 530; width: 1460; height: 340; visible: root.tab === "effects"
        enabled: Config.lockMotion.enabled; opacity: enabled ? 1 : 0.35
        Column {
            width: 690
            Option { path: "lock.fall" }
            Option { path: "lock.rise" }
            Option { path: "lock.shake" }
            Option { path: "lock.pace"; name: "Speed"; note: "How long it takes to come and go" }
            Option { path: "lock.cell"; name: "Block size" }
        }
        Column {
            x: 770; width: 690
            Option { path: "lock.heap" }
            Option { path: "lock.jumps" }
            Option { path: "lock.restless" }
        }
    }
    // This one is there without the effects too.
    Option { visible: root.tab === "effects"; x: 770; y: 734; width: 690; path: "lock.dim" }

    // The same screen without the lock.
    Item {
        y: 530; width: 1460; height: 340; visible: root.tab === "standby"
        Column {
            width: 690
            Option { path: "standby.screen"; name: "Show it on"; note: "The laptop's own screen, if it is on" }
            Option { path: "standby.popups"; name: "Pop-ups elsewhere too"; note: "Urgent ones always pop up" }
            Option { path: "standby.moving"; name: "Picture moves"; note: "Still uses less power" }
        }
        Column {
            x: 770; width: 690; spacing: 14
            Title { text: "The lock screen, without locking" }
            Small { width: 690; wrapMode: Text.Wrap; lineHeight: 1.35; font.pixelSize: 15; color: Theme.bone; text: "For a screen you only glance at while you work on another. It has the time, what is playing, today's events and your notifications in full, and anyone can read and use it. Super + Shift + L opens and closes it." }
            Small { width: 690; wrapMode: Text.Wrap; lineHeight: 1.35; text: "Pictures, slideshow, music and events are the ones set above, and the effects are the lock screen's too. Escape also closes it, when it is on the screen you are on." }
            Press { height: 42; text: "Open Standby"; base: Theme.bone; onPressed: { S.Settings.close(); S.Standby.show(); } }
        }
    }

    // Minutes run left to right, on a scale that gives the first ones room.
    Item {
        id: line
        readonly property var marks: [["idle.dim", "Dims"], ["idle.lock", "Locks"], ["idle.off", "Screen off"], ["idle.sleep", "Sleeps"]]
        readonly property var now: Config.idle
        // While one is pulled, only the drawing follows. It is saved when you let go.
        property string held: ""
        property real pulled: 0
        function minutes(path) { return held === path ? pulled : now[path.split(".")[1]]; }
        function at(m) { return 1460 * Math.sqrt(m / 62); }
        function time(x) { const m = 62 * Math.pow(Math.max(0, x) / 1460, 2), step = m < 10 ? 0.5 : m < 30 ? 1 : 5; return Math.round(m / step) * step; }
        // They stay in order: it dims, then locks and goes dark in either order, then sleeps.
        function within(path, m) {
            const n = now;
            const [from, to] = path === "idle.dim" ? [0.5, Math.min(n.lock, n.off) - 0.5] : path === "idle.sleep" ? [Math.max(n.lock, n.off) + 0.5, 60] : [n.dim + 0.5, n.sleep - 0.5];
            return Math.max(from, Math.min(to, m));
        }
        y: 530; width: 1460; height: 340; visible: root.timing
        Rectangle { width: 1460; height: 340; color: Theme.mix(Theme.panel, Theme.ink, 0.35) }
        Rectangle { x: line.at(line.minutes("idle.dim")); width: line.at(line.minutes("idle.lock")) - x; height: 340; color: Theme.mix(Theme.tile, Theme.bone, 0.08) }
        Rectangle { x: line.at(line.minutes("idle.lock")); width: line.at(line.minutes("idle.sleep")) - x; height: 340; color: Theme.mix(Theme.accent, Theme.ink, 0.72) }
        Rectangle { x: line.at(line.minutes("idle.sleep")); width: 1460 - x; height: 340; color: Theme.ink }
        Repeater { model: 61; Rectangle { required property int index; x: line.at(index + 1) - 2; y: 340 - height; width: 3; height: index % 10 === 9 ? 50 : index % 5 === 4 ? 34 : 18; color: Theme.mix(Theme.dim, Theme.bone, 0.3) } }
        Title { x: 28; y: 24; font.pixelSize: 26; text: "You leave" }
        Repeater {
            model: line.marks
            Item {
                id: mark
                required property var modelData
                required property int index
                readonly property string path: modelData[0]
                readonly property real m: line.minutes(path)
                readonly property bool on: line.held === path || pull.containsMouse
                readonly property bool flip: x + tag.width > 1460
                readonly property bool changed: Config.differing.includes(path)
                x: line.at(m); y: 6 + index * 80; z: on ? 2 : 1
                Rectangle { x: -2; width: 4; height: 340 - mark.y; color: mark.on ? Theme.acid : Theme.bone }
                Block {
                    id: tag
                    x: mark.flip ? -width : 0; width: Math.max(150, big.implicitWidth + 36, name.implicitWidth + 36); height: 74
                    color: mark.on ? Theme.acid : Theme.bone; bottomRight: mark.flip ? 0 : 18; bottomLeft: mark.flip ? 18 : 0
                    Title { id: name; x: 16; y: 9; font.pixelSize: 17; text: mark.modelData[1]; color: Theme.ink }
                    Title { id: big; x: 16; y: 31; font.pixelSize: 34; text: Math.floor(mark.m) + ":" + (mark.m % 1 ? "30" : "00"); color: Theme.ink }
                    Rectangle { visible: mark.changed; x: parent.width - 20; y: 10; width: 10; height: 10; color: Theme.ink }
                }
                MouseArea {
                    id: pull
                    property real grip: 0
                    x: tag.x; width: tag.width; height: tag.height; hoverEnabled: true; cursorShape: Qt.SizeHorCursor
                    onPressed: mouse => { grip = mapToItem(line, mouse.x, 0).x - mark.x; line.pulled = mark.m; line.held = mark.path; }
                    onPositionChanged: mouse => { if (pressed) line.pulled = line.within(mark.path, line.time(mapToItem(line, mouse.x, 0).x - grip)); }
                    onReleased: { S.Settings.set(mark.path, line.pulled); line.held = ""; }
                    onCanceled: line.held = ""
                    onDoubleClicked: S.Settings.reset(mark.path)
                    onWheel: wheel => { if (S.Settings.scrolls) { wheel.accepted = false; return; } const now = Config.value(mark.path); S.Settings.set(mark.path, line.within(mark.path, now + Math.sign(wheel.angleDelta.y) * (now < 10 ? 0.5 : 1))); }
                }
            }
        }
    }
    Small { visible: root.timing; y: 884; font.pixelSize: 15; color: Theme.bone; text: "Drag a marker to move it, or double click to put it back. They always stay in this order, so it never sleeps unlocked." }
    Small { visible: root.timing; y: 910; font.pixelSize: 14; text: "Awake, or an app that keeps the screen on, stops all four." }
    Arrange { id: arrange; y: 992 }
}
