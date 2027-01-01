import QtQuick
import qs.theme
import qs.config
import qs.components
import qs.services as S

// The first thing you see: every page on one belt. It runs to the right along the top, round the end,
// and back to the left along the bottom, so there can be any number of pages.
Item {
    id: root
    property real amount: 1            // how much of it is there
    readonly property int count: S.Settings.pages.length
    readonly property real tall: (height - 62) / 2
    readonly property int lean: 42
    // Never narrower than this. With few pages they widen, so that the belt has no holes.
    readonly property real each: Math.max(440, 2 * (width + lean) / (count - 2))
    readonly property real round: count * each
    property real place: 0
    onPlaceChanged: S.Settings.belt = place
    // How far along the belt a page is: the first half is the top row.
    function wrap(v) { return (v % round + round) % round; }
    function way(i, at) { return wrap(i * each + each + lean + at); }
    readonly property bool low: way(S.Settings.tile, place) >= round / 2

    // ---- Moving
    readonly property bool here: S.Settings.open && S.Settings.page < 0 && S.Settings.find === ""
    readonly property bool drifts: here && Config.motion.enabled && Config.motion.drift > 0 && !(Config.motion.driftSaver && S.Power.present && !S.Power.plugged)
    Timer { id: rest; interval: 4000 } // after a key or the pointer, before it moves on
    Timer { id: start; interval: 1200; running: true }
    FrameAnimation {
        running: root.drifts && !rest.running && !start.running && !slide.running && root.amount === 1
        onTriggered: {
            root.place = root.wrap(root.place + 0.35 * Config.motion.drift * Math.min(0.1, frameTime));
            // The choice stays where you can see it: when it leaves, it goes to the page behind.
            if (root.along(S.Settings.tile, root.place, root.low) > root.width + root.lean + root.each / 2) S.Settings.tile = (S.Settings.tile + root.count - 1) % root.count;
        }
    }
    NumberAnimation { id: slide; target: root; property: "place"; duration: Config.motion.enabled ? 260 * Config.motion.speed : 0; easing.type: Easing.OutCubic }
    function along(i, at, low) { return wrap(way(i, at) - (low ? round / 2 : 0)); }
    // Turns the belt, the short way, until all of a page is in that row.
    function bring(i, low, now) {
        const at = slide.running ? slide.to : place, v = along(i, at, low), first = each + lean, last = width + lean;
        const near = d => { d = wrap(d); return d > round / 2 ? d - round : d; }, a = near(first - v), b = near(last - v);
        const by = v >= first - 0.5 && v <= last + 0.5 ? 0 : Math.abs(a) < Math.abs(b) ? a : b;
        if (now) { place = wrap(at + by); return; }
        slide.stop();
        if (by !== 0 || at !== place) { slide.to = at + by; slide.start(); }
    }
    function hold() { rest.restart(); }
    // Left and right as you see them: along the bottom the pages run the other way.
    function step(by) { const row = low; hold(); S.Settings.tile = (S.Settings.tile + (row ? -by : by) + count) % count; bring(S.Settings.tile, row); }
    function middle(i) { const v = way(i, place); return v >= round / 2 ? width - (v - round / 2) + lean + each / 2 : v - each / 2 - lean; }
    function climb(by) {
        hold();
        if (low === by > 0) return;
        const from = middle(S.Settings.tile), other = !low;
        let best = -1;
        for (let i = 0; i < count; i++) if (way(i, place) >= round / 2 === other && (best < 0 || Math.abs(middle(i) - from) < Math.abs(middle(best) - from))) best = i;
        if (best >= 0) { S.Settings.tile = best; bring(best, other); }
    }
    // Where it was last time, turned until the page you come from shows.
    Component.onCompleted: { place = S.Settings.belt; bring(S.Settings.tile, low, true); }
    onRoundChanged: if (slide.running) slide.stop()

    // ---- What each page is set to now
    function places() { const at = b => ({ top: "Top", bottom: "Bottom", left: "left", right: "right", off: "off" })[S.Sides.of(S.Settings.screen, b)], a = at("top"), b = at("rail"); return a === "off" && b === "off" ? "Both off on this screen" : a === "off" ? "Only on the " + b : b === "off" ? a + " only" : a + " and " + b; }
    readonly property var lines: ({
        Colours: Theme.from === "wallpaper" ? "From your wallpaper" : Theme.from === "colour" ? "Made from " + Config.colours.colour : Theme.scheme.name + (Object.keys(Theme.mine).length ? ", with your changes" : ""),
        Bars: root.places(),
        Windows: S.Settings.forTwo + " of the screen for two windows",
        Overview: S.Settings.shown("overview.view", Config.overview.view),
        Motion: !Config.motion.enabled ? "Off" : Config.motion.windows && Config.motion.workspaces && Config.motion.pictures ? "On, everywhere" : "On, in places",
        Typeface: Theme.display.replace(" TRIAL", "") + ", " + Theme.mono,
        Notifications: S.Notifications.silenced ? "Silenced" : Config.notifications.ms / 1000 + " seconds, " + Config.notifications.popups + " at once",
        Launcher: Config.launcher.pictures + " wallpapers each time",
        Lock: "Locks after " + S.Settings.shown("idle.lock", Config.idle.lock).replace(" min", Config.idle.lock === 1 ? " minute" : " minutes"),
        Levels: "Night light from " + Config.night.from,
        Shortcuts: S.Shortcuts.all.length + " in all",
        Changes: S.Settings.differing.length === 0 ? "All at their defaults" : S.Settings.differing.length + " changed from the defaults"
    })

    // ---- The shape of a page in each row
    readonly property var highShape: { const e = each, l = lean, p = 70, q = tall - 150, h = tall; return [Qt.point(0, 0), Qt.point(e, 0), Qt.point(e, p), Qt.point(e + l, p + l), Qt.point(e + l, q - l), Qt.point(e, q), Qt.point(e, h), Qt.point(0, h), Qt.point(0, q), Qt.point(l, q - l), Qt.point(l, p + l), Qt.point(0, p)]; }
    readonly property var lowShape: highShape.map(a => Qt.point(each + lean - a.x, a.y))
    component Mask: Item { property alias points: plate.points; width: root.each + root.lean; height: root.tall; visible: false; layer.enabled: true; Plate { id: plate; anchors.fill: parent; color: "white"; edge: "white"; line: 0 } }
    Mask { id: high; points: root.highShape }
    Mask { id: below; points: root.lowShape }
    readonly property Item highMask: high
    readonly property Item lowMask: below

    Repeater { model: root.count; Tile { belt: root } }
    MouseArea {
        id: over
        property point last: Qt.point(-1, -1)
        width: root.width; height: 2 * root.tall; enabled: root.here; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
        function at(mouse) {
            const row = mouse.y >= root.tall;
            for (let i = 0; i < root.count; i++) if (root.way(i, root.place) >= root.round / 2 === row && Math.abs(root.middle(i) - mouse.x) <= root.each / 2) return i;
            return S.Settings.tile;
        }
        // Where it already was when this opened does not count.
        onPositionChanged: mouse => {
            const moved = last.x >= 0 && (last.x !== mouse.x || last.y !== mouse.y);
            last = Qt.point(mouse.x, mouse.y);
            if (moved && !slide.running) { root.hold(); S.Settings.tile = at(mouse); }
        }
        onExited: last = Qt.point(-1, -1)
        onClicked: mouse => { S.Settings.tile = at(mouse); S.Settings.show(S.Settings.tile); }
        onWheel: wheel => { root.hold(); slide.stop(); root.place = root.wrap(root.place - (wheel.angleDelta.y || wheel.angleDelta.x) * 0.8); if (root.along(S.Settings.tile, root.place, root.low) > root.width + root.lean + root.each / 2 || root.along(S.Settings.tile, root.place, root.low) < root.each / 2) S.Settings.tile = at(wheel); }
    }

    Build {
        y: root.height - 62; width: root.width; height: 62; still: true; seed: 0.6; amount: Math.max(0, root.amount * 1.25 - 0.17); from: Qt.vector2d(0, 1)
        Rectangle { anchors.fill: parent; color: Theme.ink }
        Row {
            id: keys
            x: 24; y: 18; spacing: 26
            Hint { first: true; key: "Arrows"; text: "Choose" }
            Hint { key: "Enter"; text: "Open"; run: () => S.Settings.show(S.Settings.tile) }
            Hint { key: "Type"; text: "Find a setting" }
            Hint { key: "Esc"; text: "Close"; run: () => S.Settings.close() }
        }
        Small { x: keys.x + keys.width + 40; width: root.width - x - 24; anchors.verticalCenter: parent.verticalCenter; horizontalAlignment: Text.AlignRight; elide: Text.ElideRight; font.pixelSize: 15; color: S.Settings.trouble ? Theme.signal : Theme.bone; text: S.Settings.trouble || S.Settings.pages[S.Settings.tile].about }
    }
}
