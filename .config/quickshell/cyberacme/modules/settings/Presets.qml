import QtQuick
import Quickshell
import qs.theme
import qs.config
import qs.components
import qs.services as S

// Whole bars to switch between: by hand, with a key, or by themselves.
Item {
    id: root
    signal edit()
    readonly property var screen: S.Settings.output
    readonly property bool scrolls: S.Presets.names.length > 4
    Flickable {
        id: view
        width: root.width + 20; height: 722; contentWidth: root.width; contentHeight: cards.height; clip: root.scrolls; interactive: root.scrolls; boundsBehavior: Flickable.StopAtBounds
        Grid {
            id: cards
            columns: 2; columnSpacing: 20; rowSpacing: 14
            Repeater {
                model: ScriptModel { values: S.Presets.names }
                Rectangle {
                    id: card
                    required property string modelData
                    required property int index
                    readonly property var about: S.Presets.list[modelData] ?? ({})
                    readonly property bool mine: modelData === S.Presets.current
                    readonly property var look: S.Presets.look(modelData)
                    readonly property var off: look.bar.off ?? []
                    readonly property string output: root.screen?.name ?? ""
                    width: 720; height: 354; color: Theme.ink; border { width: mine ? 3 : 1; color: mine ? Theme.acid : Theme.line }
                    TextInput {
                        id: name
                        x: 24; y: 14; width: 330; clip: true; maximumLength: 24; selectByMouse: true; activeFocusOnTab: true
                        font { family: Theme.display; bold: true; pixelSize: 26 } color: card.mine ? Theme.acid : Theme.bone; selectionColor: Theme.acid; selectedTextColor: Theme.ink
                        text: S.Presets.title(card.modelData)
                        function back() { text = Qt.binding(() => S.Presets.title(card.modelData)); }
                        readonly property bool saves: true
                        onAccepted: focus = false
                        onActiveFocusChanged: if (!activeFocus) { S.Presets.rename(card.modelData, text); back(); }
                        Keys.onEscapePressed: { back(); focus = false; }
                        Rectangle { visible: parent.activeFocus || over.hovered; y: parent.height - 1; width: parent.width; height: 2; color: parent.activeFocus ? Theme.acid : Theme.dim }
                        HoverHandler { id: over; cursorShape: Qt.IBeamCursor }
                    }
                    Small { x: 24; y: 50; readonly property int many: S.Presets.count(card.modelData); text: (card.mine ? "In use now, " : "") + many + (many === 1 ? " widget" : " widgets") + (card.off.includes("rail") ? ", no vertical bar" : card.off.includes("top") ? ", no horizontal bar" : "") }
                    Row {
                        anchors { right: parent.right; rightMargin: 20 } y: 18; spacing: 5
                        Press { visible: !card.mine; height: 38; width: 76; text: "Use"; base: Theme.bone; onPressed: S.Presets.use(card.modelData) }
                        Press { height: 38; width: 70; text: "Edit"; onPressed: { S.Presets.use(card.modelData); root.edit(); } }
                        Press { height: 38; width: 70; text: "Copy"; onPressed: S.Presets.copy(card.modelData) }
                        Press { visible: !card.mine; height: 38; width: 84; text: "Delete"; danger: true; onPressed: S.Presets.remove(card.modelData) }
                    }
                    MiniBars {
                        x: 24; y: 78; width: 672; height: 166; picture: card.index; screen: root.screen
                        bar: card.look.bar
                        looks: { const out = {}; for (const n in card.look.widgets) if (card.look.widgets[n].look) out[n] = card.look.widgets[n].look; return out; }
                        topAt: card.off.includes("top") ? "off" : Config.bar.off.includes("top") ? "top" : S.Sides.of(card.output, "top"); railAt: card.off.includes("rail") ? "off" : Config.bar.off.includes("rail") ? "left" : S.Sides.of(card.output, "rail")
                    }
                    component Choices: Item {
                        id: choices
                        property string title
                        property string what
                        property var options: []
                        width: 672; height: 46
                        Title { y: 13; font.pixelSize: 16; text: choices.title }
                        Row {
                            anchors { right: parent.right; verticalCenter: parent.verticalCenter } spacing: 4
                            Repeater { model: choices.options; Press { required property var modelData; height: 32; size: 13; implicitWidth: Math.max(38, wide.advanceWidth + 20); text: modelData[0]; selected: card.about[choices.what] === modelData[1]; onPressed: S.Presets.give(card.modelData, choices.what, modelData[1]); TextMetrics { id: wide; text: modelData[0]; font { family: Theme.mono; bold: true; pixelSize: 13 } } } }
                        }
                    }
                    Choices { x: 24; y: 250; title: "Super and"; what: "key"; options: [["None", 0], ["F1", 1], ["F2", 2], ["F3", 3], ["F4", 4], ["F5", 5], ["F6", 6]] }
                    Rectangle { x: 24; y: 296; width: 672; height: 1; color: Theme.line }
                    Choices { x: 24; y: 299; title: "By itself"; what: "when"; options: S.Presets.whens }
                }
            }
        }
    }
    Rectangle { visible: root.scrolls; x: root.width + 8; y: view.visibleArea.yPosition * view.height; width: 4; height: view.visibleArea.heightRatio * view.height; color: Theme.steel }
    Row {
        y: 738; spacing: 8
        Press { height: 46; icon: "add"; text: "Save these bars as a preset"; base: Theme.bone; onPressed: S.Presets.keep() }
        Press { height: 46; text: "Share as a file"; onPressed: S.Settings.ask("share") }
        Press { height: 46; text: "Load a file"; onPressed: S.Settings.ask("preset") }
    }
    Small { x: 640; y: 740; width: 820; wrapMode: Text.WordWrap; lineHeight: 1.35; text: "What you change belongs to the preset in use. By itself: with a monitor, while a game is open, on battery, or with little left. Afterwards the one before comes back, or the one for otherwise. Files leave out commands and your own widgets." }
}
