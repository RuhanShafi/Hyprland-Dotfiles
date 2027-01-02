import QtQuick
import Quickshell
import qs.theme
import qs.config
import qs.components
import qs.services as S

// The bars of each screen: the same on all of them or its own, which edge, how big, and when they hide.
Item {
    id: root
    signal edit(string screen)
    // Those connected, and those with bars of their own that are not here now.
    readonly property var names: Quickshell.screens.map(s => s.name).concat(Object.keys(Config.bar.screens).filter(n => !Quickshell.screens.some(s => s.name === n))).slice(0, 3)
    property string screen: S.Bars.screen || names[0]
    onNamesChanged: if (!names.includes(screen)) screen = names[0] ?? ""
    onScreenChanged: S.Bars.screen = screen
    property string profile: S.Sides.profile
    Connections { target: S.Sides; function onProfileChanged() { root.profile = S.Sides.profile; } }
    readonly property int slots: Math.max(2, names.length)
    readonly property real each: (width - (slots - 1) * 20) / slots
    readonly property bool own: S.Bars.own(screen)
    readonly property string other: names.find(n => n !== screen) ?? ""
    function here(name) { return Quickshell.screens.find(s => s.name === name) ?? null; }
    function looks(name) { const out = {}; for (const n of S.Bars.widgets) { const l = S.Widgets.get(n, "look", name); if (l) out[n] = l; } return out; }

    Row {
        spacing: 20
        Repeater {
            model: root.names
            Item {
                id: one
                required property string modelData
                required property int index
                readonly property bool chosen: modelData === root.screen
                width: root.each; height: 384
                Title { y: 8; font.pixelSize: 22; color: one.chosen ? Theme.acid : Theme.bone; text: S.Sides.title(one.modelData) }
                Small { visible: root.here(one.modelData) === null; y: 36; font.pixelSize: 12; text: "Not plugged in" }
                Row {
                    anchors.right: parent.right; spacing: 5
                    Press { height: 38; text: root.slots > 2 ? "Same" : "Same on all"; selected: !S.Bars.own(one.modelData); onPressed: { root.screen = one.modelData; S.Bars.separate(one.modelData, false); } }
                    Press { height: 38; text: "Its own"; selected: S.Bars.own(one.modelData); onPressed: { root.screen = one.modelData; S.Bars.separate(one.modelData, true); } }
                }
                MiniBars {
                    id: mini
                    y: 52; width: parent.width; height: 332; picture: one.index + 5; screen: root.here(one.modelData)
                    bar: ({ top: S.Bars.on(one.modelData, "top"), rail: S.Bars.on(one.modelData, "rail"), extras: Config.bar.extras }); looks: root.looks(one.modelData)
                    topAt: S.Sides.at(root.profile, one.modelData, "top"); railAt: S.Sides.at(root.profile, one.modelData, "rail")
                }
                Rectangle { anchors.fill: mini; color: "transparent"; border { width: one.chosen ? 3 : 1; color: one.chosen ? Theme.acid : over.containsMouse ? Theme.bone : Theme.line } }
                MouseArea { id: over; anchors.fill: mini; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.screen = one.modelData }
            }
        }
        Rectangle {
            visible: root.names.length < 2; width: root.each; height: 332; y: 52; color: "transparent"; border { width: 1; color: Theme.line }
            Small { anchors.centerIn: parent; width: 420; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; lineHeight: 1.4; text: "Plug in a monitor and it shows here. It starts with the same bars, and can have its own." }
        }
    }

    component Choice: Item {
        id: row
        property string title
        property string note
        property var options: []
        property var value
        property bool changed: false
        signal chosen(var value)
        signal back()
        width: 700; height: note !== "" ? 58 : 48
        Rectangle { y: parent.height - 1; width: parent.width; height: 1; color: Theme.line }
        Rectangle {
            visible: row.changed; x: -16; y: row.note !== "" ? 15 : 19; width: 9; height: 9; color: undo.containsMouse ? Theme.bone : Theme.acid
            MouseArea { id: undo; anchors { fill: parent; margins: -8 } hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: row.back() }
        }
        Title { y: row.note !== "" ? 10 : 14; font.pixelSize: 16; text: row.title }
        Small { visible: row.note !== ""; y: 33; font.pixelSize: 12; text: row.note }
        Row {
            anchors { right: parent.right; verticalCenter: parent.verticalCenter } spacing: 4
            Repeater { model: row.options; Press { required property var modelData; height: 34; size: 13; implicitWidth: Math.max(44, wide.advanceWidth + 24); text: modelData[0]; selected: modelData[1] === row.value; onPressed: row.chosen(modelData[1]); TextMetrics { id: wide; text: modelData[0]; font { family: Theme.mono; bold: true; pixelSize: 13 } } } }
        }
    }
    component Place: Choice {
        property string bar
        readonly property string first: S.Sides.initial(root.profile, root.screen, bar)
        value: S.Sides.at(root.profile, root.screen, bar); changed: value !== first
        onChosen: value => S.Sides.put(root.screen, bar, value, root.profile)
        onBack: S.Sides.put(root.screen, bar, first, root.profile)
    }
    component Size: Choice {
        property string key
        value: S.Bars.of(root.screen, key); changed: value !== Config.initial("bar." + key)
        onChosen: value => S.Bars.resize(root.screen, key, value)
        onBack: S.Bars.resize(root.screen, key, Config.initial("bar." + key))
    }
    component Whole: Choice {
        property string path
        value: Config.value(path); changed: Config.differing.includes(path)
        onChosen: value => Config.set(path, value)
        onBack: S.Settings.reset(path)
    }
    Column {
        y: 408
        Item {
            width: 700; height: 46
            Title { y: 8; text: S.Sides.title(root.screen) }
            Row {
                anchors.right: parent.right; spacing: 4
                Repeater { model: [["On its own", "alone"], ["With a monitor", "docked"]]; Press { required property var modelData; height: 36; size: 13; text: modelData[0] + (modelData[1] === S.Sides.profile ? ", now" : ""); selected: modelData[1] === root.profile; onPressed: root.profile = modelData[1] } }
            }
        }
        Place { title: "Horizontal bar"; bar: "top"; options: [["Top", "top"], ["Bottom", "bottom"], ["Off", "off"]] }
        Place { title: "Vertical bar"; bar: "rail"; options: [["Left", "left"], ["Right", "right"], ["Off", "off"]] }
        Size { title: "Height"; note: root.own ? "Of the horizontal bar, on this screen" : "Of the horizontal bar, on all screens"; key: "topSize"; options: [["Slim", 26], ["Normal", 30], ["Tall", 34], ["Taller", 40]] }
        Size { title: "Width"; note: root.own ? "Of the vertical bar, on this screen" : "Of the vertical bar, on all screens"; key: "railSize"; options: [["Slim", 44], ["Normal", 48], ["Wide", 54], ["Wider", 64]] }
        Item { width: 1; height: 12 }
        Row {
            spacing: 6
            Press { height: 42; text: "Edit these bars"; base: Theme.bone; onPressed: root.edit(root.screen) }
            Press { visible: root.other !== ""; height: 42; text: "Copy to " + (root.other.startsWith("eDP") ? "the laptop" : root.other); onPressed: if (S.Bars.copy(root.screen, root.other)) root.screen = root.other }
        }
    }
    Column {
        x: 760; y: 408
        Item { width: 700; height: 46; Title { y: 8; text: "For all screens" } }
        Choice {
            title: "With a monitor"; note: "And back again after"
            readonly property var few: S.Presets.names.slice(0, 5)
            options: [["Nothing", ""]].concat(few.map(n => [S.Presets.title(n), n])); value: S.Presets.when("monitor"); changed: value !== ""
            onChosen: value => { if (value === "") { if (S.Presets.when("monitor") !== "") S.Presets.give(S.Presets.when("monitor"), "when", "never"); } else S.Presets.give(value, "when", "monitor"); }
            onBack: if (S.Presets.when("monitor") !== "") S.Presets.give(S.Presets.when("monitor"), "when", "never")
        }
        Whole { title: "Hide the bars"; note: "Until I point: at the edge they are on"; path: "bar.hide"; options: [["In full screen", "full"], ["Until I point", "point"]] }
        Whole { title: "The same widget on two screens"; note: "Or only on the one you are on"; path: "bar.twice"; options: [["Show both", true], ["Where I am", false]] }
        Whole { title: "When there is no room"; note: "Shorter looks: the last ones become icons first"; path: "bar.full"; options: [["Shrink all", "shrink"], ["Shorter looks", "short"]] }
        Item { width: 1; height: 12 }
        Row { spacing: 16; Press { height: 42; text: "Use Waybar instead"; onPressed: S.Settings.waybar() } Small { y: 13; text: "Ctrl Alt W switches back" } }
    }
}
