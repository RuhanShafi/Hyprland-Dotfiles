import QtQuick
import qs.theme
import qs.config
import qs.components
import qs.modules.settings
import qs.services as S

// Where the colours come from at the top, what you can do about it in the middle, and what comes out at the bottom.
Item {
    id: root
    readonly property string from: Theme.from
    readonly property var latest: S.Palette.latest?.from === (from === "colour" ? "colour" : "image") ? S.Palette.latest : null
    Component.onCompleted: { S.Settings.aim = ""; S.Palette.open = true; }
    Component.onDestruction: S.Palette.open = false
    property string role: "accent"     // being changed, in a scheme
    readonly property var names: ({ accent: ["Accent", "Icons, bars"], music: ["Music", "Player"], quiet: ["Quiet", "Small text"], tile: ["Tile", "Buttons"], panel: ["Panel", "Backgrounds"], line: ["Line", "Frames"], acid: ["Focus", "Chosen, on"], bone: ["Bone", "Main text"], steel: ["Steel", "Second"], dim: ["Dim", "Empty"], ink: ["Ink", "Base"], signal: ["Alarm", "Danger only"] })

    // ---- Where from
    Row {
        spacing: 10
        Repeater {
            model: [["wallpaper", "Wallpaper", "New colours with every picture"], ["colour", "One colour", "Everything made from a colour you pick"], ["scheme", "Scheme", "Ready-made, and every colour is yours to change"]]
            Choice { required property var modelData; width: 480; height: 66; title: modelData[1]; detail: modelData[2]; selected: root.from === modelData[0]; onPressed: S.Settings.set("colours.from", modelData[0]) }
        }
    }

    // ---- From the wallpaper
    Item {
        visible: root.from === "wallpaper"; y: 92; width: 720; height: 290
        Shot { width: 412; height: 232; source: Theme.wallpaper; detail: Qt.size(824, 464) }
        Press { y: 244; width: 200; height: 40; text: "Open skwd"; base: Theme.bone; onPressed: { S.Settings.close(); S.Settings.start(["skwd-wall-v2"]); } }
        Title { x: 444; text: "Start from" }
        Small { x: 444; y: 28; width: 276; wrapMode: Text.Wrap; font.pixelSize: 13; text: Theme.skwd ? "Skwd picks for itself. Choose one to use matugen." : "The colours in this picture, most common first" }
        Grid {
            x: 444; y: 84; columns: 3; spacing: 14
            Repeater {
                model: root.latest?.sources ?? []
                Dab { required property string modelData; required property int index; width: 80; height: 66; color: modelData; selected: !Theme.skwd && modelData === root.latest.source; onPressed: Config.setAll([["colours.source", index]].concat(Theme.skwd ? [["colours.style", "tonal-spot"]] : [])) }
            }
        }
        Small { x: 444; y: 84; width: 276; visible: root.latest === null; text: S.Palette.problem ? "" : "Looking at the picture" }
    }
    // ---- From one colour
    Picker { visible: root.from === "colour"; y: 104; width: 720; name: "Start from"; value: Schemes.valid(Config.colours.colour) ? Config.colours.colour : Config.initial("colours.colour"); onMoved: code => S.Settings.set("colours.colour", code) }

    Column {
        visible: root.from !== "scheme"; x: 768; y: 84; width: 692
        Option { path: "colours.tone"; room: 100; enabled: !Theme.skwd; opacity: enabled ? 1 : 0.4; note: enabled ? entry.note : "Not with skwd's own style" }
        Option { path: "colours.panels"; room: 100 }
        Option { path: "colours.contrast"; room: 100 }
        Option { path: "colours.terminal" }
    }
    Item {
        visible: root.from !== "scheme"; y: 400; width: 1460; height: 290
        Title { text: "Style" }
        Small { x: 80; y: 4; color: S.Palette.problem ? Theme.signal : Theme.mix(Theme.quiet, Theme.bone, 0.45); text: S.Palette.problem ? "No new colours: " + S.Palette.problem : "How matugen makes the rest from it" }
        Grid {
            id: styles
            readonly property var list: (root.from === "wallpaper" ? [["skwd", "Skwd's own"]] : []).concat(S.Settings.styles)
            y: 36; columns: Math.ceil(list.length / 2); spacing: 10
            Repeater {
                model: styles.list
                Press {
                    id: way
                    required property var modelData
                    readonly property var c: modelData[0] === "skwd" ? Theme.skwdColours : root.latest?.styles[modelData[0]] ?? null
                    bare: true; width: Math.floor((1470 - 10 * styles.columns) / styles.columns); height: 118
                    selected: modelData[0] === "skwd" ? Theme.skwd : !Theme.skwd && Theme.style === modelData[0]
                    onPressed: S.Settings.set("colours.style", modelData[0])
                    Row { x: 8; y: 8; Repeater { model: way.c ? [[way.c.primary, 0.4], [way.c.tertiary, 0.25], [way.c.outline, 0.13], [way.c.surfaceContainer, 0.12], [way.c.surface, 0.1]] : []; Rectangle { required property var modelData; width: (way.width - 16) * modelData[1]; height: 66; color: modelData[0] } } }
                    Title { x: 12; y: 84; width: way.width - 20; elide: Text.ElideRight; font.pixelSize: 16; text: way.modelData[1]; color: way.front }
                }
            }
        }
    }

    // ---- A scheme
    Grid {
        visible: root.from === "scheme"; y: 92; columns: 2; spacing: 10
        Repeater {
            model: Schemes.list
            Press {
                id: card
                required property var modelData
                readonly property var mine: Theme.changes(modelData.id)
                readonly property var c: Object.assign({}, modelData.colours, mine)
                readonly property int edits: Object.keys(mine).length
                bare: true; width: 355; height: 140; selected: Theme.scheme.id === modelData.id
                onPressed: S.Settings.set("colours.scheme", modelData.id)
                Row { x: 8; y: 8; Repeater { model: ["accent", "music", "acid", "bone", "signal", "quiet", "tile", "panel", "ink"]; Rectangle { required property string modelData; width: (card.width - 16) / 9; height: 74; color: card.c[modelData] } } }
                Title { x: 12; y: 90; text: card.modelData.name; color: card.front }
                Small { x: 12; y: 115; font.pixelSize: 13; color: card.soft; text: card.modelData.note + (card.edits ? ", " + card.edits + " changed" : "") }
            }
        }
    }
    Column {
        visible: root.from === "scheme"; x: 768; y: 84; width: 692
        Option { path: "colours.terminal" }
        Line {
            readonly property color against: ["tile", "panel", "line", "dim", "ink"].includes(root.role) ? Theme.bone : Theme.ink
            readonly property real much: Theme.contrast(Theme.fixed[root.role], against)
            readonly property bool line: ["line", "dim"].includes(root.role)
            name: line ? root.names[root.role][0] + " carries no text" : much >= 4.5 ? root.names[root.role][0] + " is easy to read" : much >= 3 ? root.names[root.role][0] + " is harder to read" : root.names[root.role][0] + " is hard to read"
            note: "Against " + (against === Theme.bone ? "the main text" : "the base")
            Title { anchors { right: parent.right; verticalCenter: parent.verticalCenter } font.pixelSize: 22; color: parent.line || parent.much >= 3 ? Theme.bone : Theme.signal; text: parent.much.toFixed(1) + " to 1" }
        }
        Item { width: 1; height: 20 }
        Title { text: "From " + Theme.scheme.name }
        Item { width: 1; height: 12 }
        Grid {
            columns: 7; spacing: 12
            Repeater { model: Theme.scheme.swatches; Dab { required property string modelData; width: 86; height: 42; color: modelData; selected: Qt.colorEqual(modelData, Theme.fixed[root.role]); onPressed: S.Settings.paint(root.role, modelData) } }
        }
    }
    Picker { visible: root.from === "scheme"; y: 430; width: 960; name: root.names[root.role][0]; value: Theme.fixed[root.role]; onMoved: code => S.Settings.paint(root.role, code) }
    Column {
        visible: root.from === "scheme"; x: 1008; y: 430; width: 452; spacing: 12
        Title { text: "Change any colour below" }
        Small { width: 452; wrapMode: Text.Wrap; lineHeight: 1.3; text: "Click one in the strip, then set it here. Each scheme keeps its own changes." }
        Press { height: 40; text: "Put " + root.names[root.role][0] + " back"; enabled: root.role in Theme.mine; onPressed: S.Settings.paint(root.role, "") }
        Press { height: 40; text: "Put all of " + Theme.scheme.name + " back"; enabled: Object.keys(Theme.mine).length > 0; onPressed: S.Settings.paint("", "") }
    }

    // ---- What comes out. In a scheme, click one to change it.
    Row {
        y: 712
        Repeater {
            model: Schemes.roles
            Rectangle {
                id: slab
                required property string modelData
                required property int index
                readonly property color front: Theme.on(color)
                readonly property bool mine: root.from === "scheme"
                readonly property bool chosen: mine && root.role === modelData
                function pick() { if (mine) root.role = modelData; }
                width: index < 8 ? 122 : 121; height: 224; color: Theme[modelData]; border { width: ["ink", "panel"].includes(modelData) ? 1 : 0; color: Theme.line }
                activeFocusOnTab: mine
                Keys.onReturnPressed: pick()
                Keys.onSpacePressed: pick()
                Title { x: 12; y: 14; width: 100; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 14; font.pixelSize: 26; text: root.names[slab.modelData][0]; color: slab.front }
                Small { x: 12; y: 168; font { bold: true; pixelSize: 15 } text: "#" + String(slab.color).slice(-6).toUpperCase(); color: slab.front }
                Small { x: 12; y: 192; font.pixelSize: 13; text: root.names[slab.modelData][1]; color: slab.front }
                Rectangle { visible: slab.modelData in Theme.mine && slab.mine; x: 12; y: 56; width: 12; height: 12; color: slab.front }
                Rectangle { visible: slab.chosen; y: -12; width: parent.width; height: 6; color: Theme.acid }
                Rectangle { anchors { fill: parent; margins: 3 } visible: slab.mine && (over.containsMouse || slab.activeFocus && S.Popouts.keys); color: "transparent"; border { width: 2; color: slab.front } }
                MouseArea { id: over; anchors.fill: parent; enabled: slab.mine; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: slab.pick() }
            }
        }
    }
}
