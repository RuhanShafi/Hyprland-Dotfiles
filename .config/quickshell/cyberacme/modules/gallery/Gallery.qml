import QtQuick
import Quickshell
import qs.theme
import qs.config
import qs.components

// Every shared part and graphic on one page. Open with: qs -c cyberacme ipc call gallery toggle
FloatingWindow {
    id: root
    title: "CyberAcme parts"
    implicitWidth: 1360; implicitHeight: 900
    color: Theme.ink
    property real level: 0.6
    property bool flag: true
    readonly property int waiting: Graphics.names.filter(name => Graphics.isPlaceholder(name)).length

    component Heading: Label { role: "display"; font.pixelSize: Theme.large }
    component Part: Column { property alias title: head.text; spacing: 12; Heading { id: head } }

    Flickable {
        anchors { fill: parent; margins: Theme.pad }
        contentHeight: page.height; clip: true
        Column {
            id: page
            width: parent.width; spacing: 32

            Row {
                spacing: 32
                Label { role: "display"; font.pixelSize: 64; text: "CyberAcme" }
                Column {
                    anchors.verticalCenter: parent.verticalCenter; spacing: 6
                    Label { text: Theme.display + ", " + Theme.mono + ", " + Theme.text; color: Theme.quiet }
                    Label {
                        text: Config.problem || (Theme.live ? "Colours follow the wallpaper" : "Wallpaper colours not found, using defaults")
                        color: Config.problem ? Theme.signal : Theme.bone
                    }
                }
            }

            Part {
                title: "Colours"
                Flow {
                    width: page.width; spacing: 6
                    Repeater {
                        model: ["accent", "music", "panel", "tile", "line", "quiet", "ink", "bone", "steel", "dim", "acid", "signal"]
                        Rectangle {
                            required property string modelData
                            width: 102; height: 64; color: Theme[modelData]
                            border { width: 1; color: Theme.line }
                            Label { x: 10; y: 38; font.pixelSize: Theme.small; text: parent.modelData; color: Theme.on(parent.color) }
                        }
                    }
                }
            }

            Flow {
                width: page.width; spacing: 48
                Part {
                    title: "Levels"
                    Ruler { value: root.level }
                    SegmentBar { width: 298; value: root.level; editable: true; onMoved: value => root.level = value }
                    Label { text: Math.round(root.level * 100) + "%, drag or scroll the bar"; color: Theme.quiet }
                }
                Part {
                    title: "Battery"
                    Row {
                        spacing: 16
                        BatteryCell { level: root.level }
                        BatteryCell { level: root.level; upright: true }
                        BatteryCell { level: 0.12; upright: true }
                    }
                }
                Part {
                    title: "Switch"
                    Switch { on: root.flag; onToggled: on => root.flag = on }
                    Switch { on: !root.flag; onToggled: on => root.flag = !on }
                    Switch { on: true; enabled: false }
                }
                Part {
                    title: "History"
                    History { width: 240; height: 64; count: 24; alert: 0.6; values: Array.from({ length: 24 }, (_, i) => 0.35 + 0.3 * Math.sin(i / 2.2)) }
                }
                Part {
                    title: "Panel"
                    Block {
                        width: 240; height: 84; outline: Theme.accent; topRight: Theme.cut
                        Label { x: 18; y: 16; role: "display"; font.pixelSize: 28; text: "Awake" }
                        Label { x: 18; y: 50; text: "Screen stays on"; color: Theme.quiet; font.pixelSize: Theme.small }
                    }
                }
            }

            Part {
                title: "Wallpaper"
                Flow {
                    width: page.width; spacing: 16
                    DitherStrip { width: 48; height: 240 }
                    DitherStrip { width: 48; height: 240; colour: 1 }
                    DitherStrip { width: 600; height: 30; fade: Qt.vector2d(1, 0) }
                    DitherStrip { width: 420; height: 240; fade: Qt.vector2d(0, 0) }
                }
            }

            Part {
                title: "Graphics"
                Label { text: root.waiting + " of " + Graphics.names.length + " are placeholders. Yours go in theme/graphics/ with the same name."; color: Theme.quiet }
                Flow {
                    width: page.width; spacing: 6
                    Repeater {
                        model: Graphics.names
                        Rectangle {
                            required property string modelData
                            readonly property bool yours: !Graphics.isPlaceholder(modelData)
                            width: 158; height: 96; color: Theme.panel
                            border { width: yours ? 2 : 0; color: Theme.acid }
                            Glyph { anchors.horizontalCenter: parent.horizontalCenter; y: 18; width: 130; height: 32; name: parent.modelData }
                            Label { x: 6; y: 66; width: 146; horizontalAlignment: Text.AlignHCenter; font.pixelSize: Theme.small; text: parent.modelData; color: parent.yours ? Theme.acid : Theme.quiet }
                        }
                    }
                }
            }
        }
    }
}
