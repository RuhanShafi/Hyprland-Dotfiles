import QtQuick
import QtQuick.Effects
import qs.theme
import qs.config
import qs.components
import qs.modules.settings
import qs.services as S

Item {
    component Tag: Row {
        property string size
        property string word
        spacing: 10
        Rectangle { width: number.implicitWidth + 20; height: 40; color: Theme.accent; Title { id: number; anchors.centerIn: parent; font.pixelSize: 24; text: parent.parent.size; color: Theme.ink } }
        Rectangle { width: words.implicitWidth + 16; height: 40; color: Theme.ink; Small { id: words; anchors.centerIn: parent; font { bold: true; pixelSize: 15 } color: Theme.bone; text: parent.parent.word } }
    }
    // A measured length, across or down.
    component Dim: Item {
        id: dim
        property bool down: false
        property color color: Theme.accent
        Rectangle { width: dim.down ? 3 : dim.width; height: dim.down ? dim.height : 3; color: dim.color }
        Repeater { model: 2; Rectangle { required property int index; x: dim.down ? -9 : index * (dim.width - 3); y: dim.down ? index * (dim.height - 3) : -9; width: dim.down ? 21 : 3; height: dim.down ? 3 : 21; color: dim.color } }
    }
    Item {
        id: view
        readonly property var now: Config.windows
        readonly property real half: now.between * 5
        readonly property real edge: 90 + now.edge * 10
        width: 900; height: 936; clip: true
        // One of your pictures, and what of it comes through the windows: as blurred, and as much, as they really let through.
        Image { id: back; x: -380; width: 1664; height: 936; asynchronous: true; fillMode: Image.PreserveAspectCrop; sourceSize.width: 1664; source: S.Settings.photo(1) }
        Item {
            id: panes
            anchors.fill: parent; visible: false; layer.enabled: true
            Pane { x: 490 - view.half - width; y: view.edge; width: 900; height: 1300; zoom: 10; color: "white"; edge: "white" }
            Pane { x: 490 + view.half; y: view.edge; width: 900; height: 1300; zoom: 10; color: "white"; edge: "white" }
        }
        Item {
            anchors.fill: parent; visible: view.now.blur > 0
            layer.enabled: visible; layer.effect: MultiEffect { maskEnabled: true; maskSource: panes; maskThresholdMin: 0.5; maskSpreadAtMin: 0.2 }
            MultiEffect { x: -380; width: 1664; height: 936; source: back; blurEnabled: true; blur: Math.min(1, view.now.blur / 10 + 0.2); blurMax: 64; autoPaddingEnabled: false }
        }
        Pane { x: 490 - view.half - width; y: view.edge; width: 900; height: 1300; zoom: 10; color: Qt.alpha(Theme.ink, view.now.active / 100) }
        Pane { x: 490 + view.half; y: view.edge; width: 900; height: 1300; zoom: 10; color: Qt.alpha(Theme.ink, view.now.others / 100); edge: Theme.mix(Theme.line, view.now.tint ? Theme.accent : Theme.line, 0.3) }
        Rectangle { width: 900; height: 90; color: Theme.ink; Title { x: 28; y: 32; font.pixelSize: 24; text: "Top bar"; color: Theme.mix(Theme.dim, Theme.bone, 0.3) } }
        Dim { visible: view.now.edge > 0; x: 130; y: 90; width: 3; height: view.now.edge * 10; down: true }
        Tag { x: 156; y: Math.max(98, 90 + view.now.edge * 5 - 20); size: view.now.edge; word: "Edge gap" }
        Dim { visible: view.now.between > 0; x: 490 - view.half; y: 640; width: view.half * 2 }
        Tag { x: 490 + view.half + view.now.border * 10 + 24; y: 620; size: view.now.between; word: "Between two" }
        Dim { visible: view.now.corners !== "square" && view.now.corner > 0; x: 490 - view.half - width; y: view.edge + view.now.corner * 10 + 30; width: view.now.corner * 10 }
        Tag { x: 40; y: Math.min(560, view.edge + view.now.corner * 10 + 10); size: view.now.corners === "square" ? 0 : view.now.corner; word: "Corner" }
        Dim { visible: view.now.border > 0; x: 490 - view.half - width; y: 850; width: view.now.border * 10; color: Theme.bone }
        Tag { x: 40; y: 830; size: view.now.border; word: "Border" }
        Title { x: 40; y: 690; font.pixelSize: 40; text: "In use"; color: Theme.acid }
        Small { x: 40; y: 744; font.pixelSize: 16; color: Theme.bone; text: view.now.active + "% solid" }
        Title { x: 640; y: 690; font.pixelSize: 40; text: "Waiting"; color: Theme.mix(Theme.quiet, Theme.bone, 0.45) }
        Small { x: 640; y: 744; font.pixelSize: 16; text: view.now.others + "% solid" }
    }
    Column {
        x: 948; y: -8; width: 512
        Option { path: "windows.edge" }
        Option { path: "windows.between" }
        Option { path: "windows.border" }
        Option { path: "windows.corner" }
        Option { path: "windows.corners" }
        Option { path: "windows.active" }
        Option { path: "windows.others" }
        Option { path: "windows.blur" }
        Option { path: "windows.shadow" }
        Option { path: "windows.tint" }
        Option { path: "workspaces.fold" }
        Item { width: 512; height: 120; Title { y: 22; font.pixelSize: 76; text: S.Settings.forTwo } Small { x: 250; y: 36; lineHeight: 1.4; text: "of the screen, with two\nwindows side by side" } }
        Small { lineHeight: 1.4; text: "None of this is written to your Hyprland files,\nso without the shell they decide again." }
    }
}
