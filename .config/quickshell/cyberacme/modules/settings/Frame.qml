import QtQuick
import qs.theme
import qs.config
import qs.components
import qs.services as S

// An open page between the blades of the others, and what you can do from any page along the bottom.
// Turning sends the next blade across the screen with its page behind it, as on the Xbox 360.
Item {
    id: root
    property real amount: 1            // how much of it is there
    readonly property int page: S.Settings.page >= 0 ? S.Settings.page : S.Settings.tile
    readonly property int count: S.Settings.pages.length
    property real goal: page           // counted on without end, so that it can go round
    property real at: goal
    Component.onCompleted: { goal = page; at = page; }
    onPageChanged: {
        if (S.Settings.page < 0) return;
        // The short way round decides which way it goes.
        let by = blades.name(page - blades.name(Math.round(goal)));
        if (by > count / 2) by -= count;
        if (by === 0) return;
        goal += by;
        if (!Config.motion.enabled) { at = goal; return; }
        // Further away takes a little longer, but never as long as one by one.
        // One press while it moves carries on at speed.
        go.easing.type = go.running ? Easing.OutCubic : Easing.InOutCubic;
        go.stop(); go.to = goal; go.duration = Math.min(900, 460 * Math.sqrt(Math.max(1, Math.abs(goal - at)))) * Config.motion.speed; go.start();
    }
    NumberAnimation { id: go; target: root; property: "at" }
    // One for even pages and one for odd ones, so that a page stays where it was loaded.
    readonly property int even: blades.base % 2 === 0 ? blades.base : blades.base + 1
    readonly property int odd: blades.base % 2 === 0 ? blades.base + 1 : blades.base
    Sheet { id: one; anchors.fill: parent; ring: blades; place: root.even; goal: root.goal; amount: root.amount }
    Sheet { id: two; anchors.fill: parent; ring: blades; place: root.odd; goal: root.goal; amount: root.amount }
    Ring { id: blades; anchors.fill: parent; z: 1; at: root.at; amount: root.amount }

    readonly property bool all: S.Settings.pages[page].file === "Changes"
    readonly property bool any: all ? S.Settings.differing.length > 0 : S.Settings.differing.some(p => S.Settings.entry(p).page === page)
    Build {
        x: one.before; y: root.height - 48; width: root.width - 2 * one.before; height: 34; still: true; seed: 0.6; from: Qt.vector2d(0, 1); amount: root.amount
        Row {
            y: 3; spacing: 20
            Hint { first: true; key: "\u2190 \u2192"; text: "Turn"; run: () => S.Settings.turn(1) }
            Hint { key: "Tab"; text: "Go through" }
            Hint { key: "Ctrl Z"; text: "Undo"; enabled: Config.past.length > 0; run: () => Config.undo() }
            Hint { key: "Type"; text: "Find" }
            Hint { key: "Esc"; text: "All pages"; run: () => S.Settings.show(-1) }
        }
        Row {
            anchors.right: parent.right; spacing: 18
            Row {
                visible: root.any && !root.all; spacing: 8; anchors.verticalCenter: parent.verticalCenter
                Rectangle { width: 10; height: 10; color: Theme.acid; anchors.verticalCenter: parent.verticalCenter }
                Small { font.pixelSize: 13; text: "puts one back" }
            }
            Press { visible: root.all || S.Settings.all.some(e => e.page === root.page); height: 34; size: 13; text: root.all ? "Reset all" : "Reset page"; danger: root.all && root.any; enabled: root.any; onPressed: if (root.all) S.Settings.resetAll(); else S.Settings.resetPage(root.page) }
            Ticks { page: root.page; reach: blades.reach; anchors.verticalCenter: parent.verticalCenter }
        }
    }
}
