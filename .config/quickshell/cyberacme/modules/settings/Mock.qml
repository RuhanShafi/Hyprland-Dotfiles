import QtQuick
import qs.theme
import qs.components
import qs.services as S

// What is inside a window, drawn by hand: for pictures of windows that must not show what you have open.
// kind: terminal, web, code, files, music, calendar. `zoom` is its size against a real one.
Item {
    id: root
    property string kind: "terminal"
    property real zoom: 1
    property int seed: 0               // which of your pictures it shows
    readonly property var kinds: ({ terminal: terminal, web: web, code: code, files: files, music: music, calendar: calendar })
    clip: true
    component Say: Label { elide: Text.ElideNone; font.pixelSize: 15 }
    component Photo: Image { property int shot: 0; asynchronous: true; fillMode: Image.PreserveAspectCrop; mipmap: true; source: S.Settings.shot(root.seed + shot, true) }
    // Coloured words in a row: [[text, colour], ...]
    component Words: Row { property var list: []; property int size: 15; Repeater { model: parent.list; Say { required property var modelData; text: modelData[0]; color: modelData[1]; font.pixelSize: parent.size } } }

    Loader {
        x: 26 * root.zoom; y: 22 * root.zoom; width: root.width / root.zoom - 52; height: root.height / root.zoom - 44
        scale: root.zoom; transformOrigin: Item.TopLeft
        sourceComponent: root.kinds[root.kind] ?? null
    }

    Component {
        id: terminal
        Column {
            spacing: 9
            Words { list: [["~/dotfiles ", Theme.accent], ["main ", Theme.quiet], ["> ", Theme.acid], ["fastfetch", Theme.bone]] }
            Row {
                spacing: 30
                Glyph { y: 8; width: 118; height: 118; name: "logo"; color: Theme.accent }
                Column {
                    spacing: 6
                    Repeater {
                        model: [["System", "Arch Linux"], ["Desktop", "Hyprland"], ["Shell", "zsh"], ["Font", Theme.mono], ["Uptime", "3 hours, 12 minutes"]]
                        Words { required property var modelData; list: [[modelData[0].padEnd(10), Theme.accent], [modelData[1], Theme.bone]] }
                    }
                    Row { Repeater { model: [Theme.signal, Theme.accent, Theme.music, Theme.acid, Theme.bone, Theme.steel, Theme.dim]; Rectangle { required property color modelData; width: 26; height: 16; color: modelData } } }
                }
            }
            Words { list: [["~/dotfiles ", Theme.accent], ["main ", Theme.quiet], ["> ", Theme.acid], ["ls", Theme.bone]] }
            Repeater {
                model: [[["assets      ", Theme.accent], ["install.sh  ", Theme.acid], ["README.md", Theme.bone]], [["scripts     ", Theme.accent], ["wallpapers  ", Theme.accent], ["LICENSE", Theme.bone]]]
                Words { required property var modelData; list: modelData }
            }
            Words { list: [["~/dotfiles ", Theme.accent], ["main ", Theme.quiet], ["> ", Theme.acid]]; Rectangle { width: 9; height: 18; color: Theme.bone } }
        }
    }
    Component {
        id: web
        Item {
            id: page
            Row {
                spacing: 4
                Repeater { model: ["Night trains", "Weather", "Maps"]; Rectangle { required property string modelData; required property int index; width: Math.min(190, page.width / 3.4); height: 34; color: index ? Theme.panel : Theme.tile; clip: true; Say { x: 14; y: 8; font.pixelSize: 14; text: parent.modelData; color: parent.index ? Theme.quiet : Theme.bone } Rectangle { visible: !parent.index; y: 32; width: parent.width; height: 2; color: Theme.acid } } }
            }
            Rectangle { y: 42; width: page.width; height: 36; color: Theme.tile; Glyph { x: 12; y: 10; width: 16; height: 16; name: "lock"; color: Theme.quiet } Say { x: 38; y: 9; font.pixelSize: 14; color: Theme.quiet; text: "nighttrains.example/north" } }
            Photo { y: 96; width: page.width; height: Math.max(120, page.height * 0.42); sourceSize.width: 1000; clip: true }
            Label { id: head; y: 96 + Math.max(120, page.height * 0.42) + 20; width: page.width; role: "display"; font.pixelSize: Math.min(38, page.width / 16); text: "North by night train"; color: Theme.bone }
            Label { y: head.y + head.height + 12; width: Math.min(page.width, 720); role: "text"; font.pixelSize: 17; lineHeight: 1.35; wrapMode: Text.Wrap; color: Theme.mix(Theme.quiet, Theme.bone, 0.5); text: "The last carriage leaves at ten. By the time the lights go down you are past the harbour, and the line runs along the water until morning. Bring something warm, and sit on the left. The dining car opens again at six, just as the mountains come into view." }
        }
    }
    Component {
        id: code
        Item {
            id: editor
            readonly property color word: Theme.accent
            readonly property color name: Theme.bone
            readonly property color value: Theme.music
            readonly property color note: Theme.quiet
            Column {
                visible: editor.width > 560; width: 170; spacing: 12
                Repeater { model: [["theme", 0], ["Theme.qml", 1], ["Schemes.qml", 1], ["services", 0], ["Clock.qml", 1], ["Weather.qml", 1], ["shell.qml", 0], ["README.md", 0]]; Say { required property var modelData; required property int index; x: modelData[1] * 18; font.pixelSize: 14; text: modelData[0]; color: index === 4 ? Theme.acid : Theme.quiet } }
            }
            Column {
                x: editor.width > 560 ? 200 : 0; spacing: 7
                Repeater {
                    model: [[["// Counts down, and says so when it is over.", editor.note]], [["Item", editor.word], [" {", editor.name]], [["    property int ", editor.word], ["left: ", editor.name], ["900", editor.value]], [["    readonly property string ", editor.word], ["shown: ", editor.name], ["clock", editor.value], ["(left)", editor.name]], [["    signal ", editor.word], ["finished()", editor.name]], [["", editor.name]], [["    Timer", editor.word], [" {", editor.name]], [["        interval: ", editor.name], ["1000", editor.value]], [["        repeat: ", editor.name], ["true", editor.value]], [["        running: ", editor.name], ["left > 0", editor.value]], [["        onTriggered: ", editor.name], ["if", editor.word], [" (--left === ", editor.name], ["0", editor.value], [") finished()", editor.name]], [["    }", editor.name]], [["", editor.name]], [["    Label", editor.word], [" {", editor.name]], [["        text: ", editor.name], ["shown", editor.value]], [["        font.pixelSize: ", editor.name], ["48", editor.value]], [["    }", editor.name]], [["}", editor.name]]]
                    Row { id: line; required property var modelData; required property int index; spacing: 22; Say { width: 22; horizontalAlignment: Text.AlignRight; font.pixelSize: 15; text: line.index + 1; color: line.index === 10 ? Theme.acid : Theme.dim } Words { list: line.modelData } }
                }
            }
        }
    }
    Component {
        id: files
        Item {
            id: folder
            readonly property int side: width > 560 ? 180 : 0
            Column { visible: folder.side > 0; spacing: 14; Repeater { model: ["Home", "Documents", "Downloads", "Music", "Pictures", "Videos"]; Say { required property string modelData; text: modelData; color: modelData === "Pictures" ? Theme.acid : Theme.quiet } } }
            Label { x: folder.side; role: "display"; font.pixelSize: 24; text: "Wallpapers" }
            Grid {
                id: all
                readonly property real each: (folder.width - folder.side - 3 * 14) / 4
                x: folder.side; y: 48; columns: 4; columnSpacing: 14; rowSpacing: 16
                Repeater { model: 16; Column { required property int index; spacing: 7; Photo { shot: parent.index; width: all.each; height: all.each * 9 / 16; sourceSize.width: 400; clip: true } Say { width: all.each; elide: Text.ElideRight; font.pixelSize: 13; color: parent.index === 1 ? Theme.acid : Theme.quiet; text: ["Harbour", "Night train", "Rooftops", "First snow", "Signal", "Low tide", "Overpass", "Lanterns", "Static", "Greenhouse", "Platform 9", "Dust", "Relay", "Coastline", "Embers", "Orbit"][parent.index] } } }
            }
        }
    }
    Component {
        id: music
        Item {
            id: player
            readonly property real cover: Math.min(width, height * 0.56)
            Photo { id: art; width: player.cover; height: player.cover; sourceSize.height: 700; clip: true }
            Label { id: song; y: art.height + 22; width: player.width; role: "display"; font.pixelSize: 30; text: "Platform nine" }
            Say { id: by; y: song.y + 40; text: "The Night Trains"; color: Theme.quiet }
            Row { id: wave; y: by.y + 36; spacing: 3; Repeater { model: Math.max(0, Math.floor(player.width / 8)); Rectangle { required property int index; readonly property real loud: 0.25 + 0.75 * Math.abs(Math.sin(index * 0.9) * Math.cos(index * 0.37 + 1)); y: 22 - height / 2; width: 5; height: 44 * loud; color: index < player.width / 8 * 0.4 ? Theme.music : Theme.dim } } }
            Row { y: wave.y + 62; spacing: 8; Repeater { model: ["previous", "pause", "next"]; Rectangle { required property string modelData; width: modelData === "pause" ? 84 : 52; height: 46; color: modelData === "pause" ? Theme.acid : Theme.tile; Glyph { anchors.centerIn: parent; width: 20; height: 20; name: parent.modelData; color: parent.modelData === "pause" ? Theme.ink : Theme.bone } } } }
        }
    }
    Component {
        id: calendar
        Item {
            id: month
            readonly property date now: new Date(S.Settings.now)
            readonly property int first: (new Date(now.getFullYear(), now.getMonth(), 1).getDay() + 6) % 7
            readonly property int days: new Date(now.getFullYear(), now.getMonth() + 1, 0).getDate()
            readonly property real each: (width - 6 * 6) / 7
            Label { role: "display"; font.pixelSize: 30; text: Qt.formatDate(month.now, "MMMM yyyy") }
            Grid {
                y: 56; columns: 7; spacing: 6
                Repeater { model: month.days + month.first; Rectangle { required property int index; readonly property int day: index - month.first + 1; readonly property bool today: day === month.now.getDate(); width: month.each; height: Math.max(36, (month.height - 56) / 6 - 6); color: day < 1 ? "transparent" : today ? Theme.acid : Theme.panel; Label { x: 10; y: 8; visible: parent.day > 0; role: "display"; font.pixelSize: 17; text: parent.day; color: parent.today ? Theme.ink : Theme.bone } Rectangle { visible: parent.day % 6 === 3 && !parent.today; x: 10; y: parent.height - 12; width: parent.width - 20; height: 4; color: Theme.accent } } }
            }
        }
    }
}
