import QtQuick
import Quickshell.Io
import qs.theme
import qs.config
import qs.components
import qs.modules.settings
import qs.services as S

// Three jobs, each with a font of your own. Choose a job at the top, then any font in the list.
Item {
    id: root
    readonly property var jobs: [
        { path: "fonts.display", text: "AR7", bold: true, using: Theme.display },
        { path: "fonts.mono", text: "g8%", bold: false, using: Theme.mono },
        { path: "fonts.text", text: "Aa,", bold: false, using: Theme.text }
    ]
    property int job: Math.max(0, jobs.findIndex(j => j.path === S.Settings.aim))
    Component.onCompleted: { S.Settings.aim = ""; seek(); }
    readonly property string path: jobs[job].path
    readonly property string using: jobs[job].using
    property string tried: ""          // pointed at, and shown on the card until you move away
    onJobChanged: { tried = ""; seek(); }

    // ---- Every font there is
    readonly property var all: [...new Set(Qt.fontFamilies())].sort((a, b) => a.localeCompare(b))
    property var even: []              // those where every letter is as wide
    Process {
        running: true; command: ["fc-list", ":spacing=100", "family"]
        stdout: StdioCollector { onStreamFinished: root.even = [...new Set(text.split(/[\n,]/).map(f => f.trim()))] }
    }
    property string kind: "all"
    readonly property var list: {
        const words = find.text.toLowerCase().split(/\s+/).filter(w => w);
        const from = kind === "nerd" ? all.filter(f => /nerd font/i.test(f)) : kind === "even" ? all.filter(f => even.includes(f) || /nerd font/i.test(f)) : all;
        return words.length === 0 ? from : from.filter(f => words.every(w => f.toLowerCase().includes(w))).sort((a, b) => b.toLowerCase().startsWith(words[0]) - a.toLowerCase().startsWith(words[0]));
    }
    onListChanged: { tried = ""; seek(); }
    function seek() { fonts.currentIndex = list.indexOf(using); fonts.positionViewAtIndex(Math.max(0, fonts.currentIndex), ListView.Center); }
    // The defaults stay behind it, in case you remove the font one day.
    function choose(font) { S.Settings.set(path, [font].concat(Config.initial(path).filter(f => f !== font))); }

    Row {
        spacing: 13
        Repeater {
            model: root.jobs.length
            Item {
                id: card
                required property int index
                readonly property var about: root.jobs[index]
                readonly property bool on: index === root.job
                readonly property string family: on && root.tried || about.using
                readonly property bool changed: Config.differing.includes(about.path)
                width: 478; height: 384; clip: true
                Rectangle { anchors.fill: parent; color: card.on ? Theme.bone : over.containsMouse ? Theme.steel : Theme.mix(Theme.steel, Theme.ink, 0.35) }
                // Fills the card whatever the font, by the shape of its letters.
                TextMetrics { id: shape; font { family: card.family; bold: card.about.bold; pixelSize: 200 } text: card.about.text }
                readonly property rect box: shape.tightBoundingRect
                readonly property real zoom: Math.min(410 / Math.max(1, box.width), 226 / Math.max(1, box.height))
                Rectangle { y: 274; width: 478; height: 2; color: Theme.signal }
                Rectangle { y: Math.round(274 + card.box.y * card.zoom); width: 478; height: 2; color: Theme.signal }
                Text {
                    x: 30 - card.box.x * card.zoom; y: 274 - baselineOffset
                    renderType: Text.CurveRendering; textFormat: Text.PlainText
                    font { family: card.family; bold: card.about.bold; pixelSize: Math.round(200 * card.zoom) } text: card.about.text; color: Theme.ink
                }
                Block {
                    y: 310; width: 478; height: 74; color: card.on ? Theme.acid : Theme.ink
                    Title { x: 20; y: 12; font.pixelSize: 21; text: S.Settings.entry(card.about.path).name; color: card.on ? Theme.ink : Theme.bone }
                    Small { x: 20; y: 43; width: 438; elide: Text.ElideRight; text: card.family; color: card.on ? Theme.ink : Theme.bone }
                }
                MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.job = card.index }
                Press { anchors { right: parent.right; rightMargin: 16 } y: 328; height: 38; visible: card.changed; text: "Default"; base: Theme.ink; onPressed: S.Settings.reset(card.about.path) }
            }
        }
    }

    // ---- The list
    Rectangle {
        y: 404; width: 520; height: 48; color: Theme.bone; border { width: 3; color: find.activeFocus ? Theme.acid : Theme.bone }
        Glyph { x: 14; y: 13; width: 22; height: 22; name: "search"; color: Theme.ink }
        Label { x: 50; anchors.verticalCenter: parent.verticalCenter; visible: find.text === ""; font.pixelSize: 16; text: "Find a font"; color: Theme.mix(Theme.ink, Theme.bone, 0.35) }
        TextInput {
            id: find
            anchors { fill: parent; leftMargin: 50; rightMargin: 14 }
            verticalAlignment: TextInput.AlignVCenter; clip: true; maximumLength: 60; activeFocusOnTab: true; selectByMouse: true
            font { family: Theme.mono; pixelSize: 16; bold: true } color: Theme.ink; selectionColor: Theme.acid; selectedTextColor: Theme.ink
            function go(by) { fonts.currentIndex = Math.max(0, Math.min(root.list.length - 1, fonts.currentIndex + by)); root.tried = root.list[fonts.currentIndex] ?? ""; }
            Keys.onDownPressed: go(1)
            Keys.onUpPressed: go(-1)
            onAccepted: { const font = root.list[Math.max(0, fonts.currentIndex)]; if (font) root.choose(font); }
            Keys.onEscapePressed: { if (text !== "") text = ""; else focus = false; }
        }
    }
    Row {
        x: 532; y: 404; spacing: 4
        Repeater {
            model: [["All", "all"], ["Nerd Fonts", "nerd"], ["Fixed width", "even"]]
            Press { required property var modelData; height: 48; text: modelData[0]; selected: root.kind === modelData[1]; onPressed: root.kind = modelData[1] }
        }
    }
    ListView {
        id: fonts
        y: 460; width: 880; height: 476; clip: true; boundsBehavior: Flickable.StopAtBounds; cacheBuffer: 0; reuseItems: true
        highlightMoveDuration: 0; model: root.list
        delegate: Rectangle {
            id: row
            required property string modelData
            required property int index
            readonly property bool on: modelData === root.using
            readonly property bool near: modelData === root.tried
            readonly property color front: on || near ? Theme.ink : Theme.bone
            width: 866; height: 52; color: on ? Theme.acid : near ? Theme.bone : index % 2 ? Theme.mix(Theme.panel, Theme.ink, 0.35) : Theme.ink
            Small { x: 20; anchors.verticalCenter: parent.verticalCenter; width: 380; elide: Text.ElideRight; font.pixelSize: 15; text: row.modelData; color: row.front }
            Text { x: 420; width: 430; height: 52; clip: true; verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight; textFormat: Text.PlainText; font { family: row.modelData; pixelSize: 23; bold: root.job === 0 } text: "Friday 1 January 07:45"; color: row.front }
            MouseArea { anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onPositionChanged: root.tried = row.modelData; onExited: if (root.tried === row.modelData) root.tried = ""; onClicked: root.choose(row.modelData) }
        }
        Small { visible: fonts.count === 0; x: 20; y: 18; text: "No font by that name" }
    }
    Rectangle {
        visible: fonts.contentHeight > fonts.height; x: 874; y: 460; width: 6; height: 476; color: Theme.mix(Theme.tile, Theme.ink, 0.3)
        Rectangle { width: 6; height: Math.max(40, 476 * fonts.visibleArea.heightRatio); y: (476 - height) * Math.max(0, Math.min(1, (fonts.contentY - fonts.originY) / Math.max(1, fonts.contentHeight - fonts.height))); color: Theme.acid }
    }

    // ---- All three together
    Block {
        x: 908; y: 404; width: 552; height: 532; color: Theme.ink; outline: Theme.line; bottomRight: 34
        readonly property string heading: root.job === 0 && root.tried || Theme.display
        readonly property string reading: root.job === 1 && root.tried || Theme.mono
        readonly property string sentence: root.job === 2 && root.tried || Theme.text
        id: both
        Title { x: 30; y: 28; width: 492; font { family: both.heading; pixelSize: 50 } fontSizeMode: Text.HorizontalFit; minimumPixelSize: 20; text: "Friday 1 January" }
        Label { x: 30; y: 112; width: 492; height: 96; clip: true; wrapMode: Text.Wrap; elide: Text.ElideNone; lineHeight: 1.3; font { family: both.sentence; pixelSize: 19 } text: "Rain until four, then clear. You have two notifications and nothing is due today." }
        Row { x: 30; y: 232; spacing: 24; Repeater { model: [["01:52", "Time"], ["11°", "Outside"], ["45%", "Battery"]]; Column { required property var modelData; width: 148; Title { width: 148; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 20; font { family: both.heading; pixelSize: 46 } text: parent.modelData[0] } Small { font.family: both.reading; text: parent.modelData[1] } } } }
        Small { x: 30; y: 356; width: 492; elide: Text.ElideRight; color: Theme.bone; font { family: both.reading; pixelSize: 15 } text: "~/dotfiles  git status  0 1 2 3 4 5 6 7 8 9" }
        Small { x: 30; y: 388; width: 492; elide: Text.ElideRight; font.family: both.reading; text: "Small text, as in notes like this one" }
        Rectangle { x: 30; y: 432; width: 492; height: 1; color: Theme.line }
        Small { x: 30; y: 450; width: 470; wrapMode: Text.Wrap; lineHeight: 1.3; text: "The bars, panels and lock screen all follow. " + (Config.colours.apps && Config.colours.appsFont ? "Apps use the one for sentences. " : "") + "The terminal keeps the font in kitty.conf." }
    }
}
