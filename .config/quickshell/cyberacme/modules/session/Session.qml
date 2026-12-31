import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.theme
import qs.config
import qs.components
import qs.services as S

// Lock, sleep, log out, restart and shut down, across the whole screen.
// Point at one or press its letter to open it. Enter does it, Esc leaves.
PanelWindow {
    id: root
    property int chosen: -1
    property real tick: 0
    readonly property bool shown: S.Session.open && backingWindowVisible
    readonly property int count: S.Session.choices.length
    readonly property real wide: Math.round(width * 0.479)
    readonly property real narrow: (width - wide) / (count - 1)

    WlrLayershell.namespace: "cyberacme:session"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: S.Session.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; left: true; right: true; bottom: true }
    color: "transparent"
    mask: Region { item: S.Session.open ? all : null }

    // The stripes move in steps, so they need no more frames than this.
    Timer { interval: 70; repeat: true; running: root.visible && Config.motion.enabled; onTriggered: root.tick++ }

    function choose(index) { if (S.Session.doing === "" && S.Session.open) { if (chosen !== index) S.Session.problem = ""; chosen = index; } }
    function go() { if (chosen >= 0 && S.Session.open) S.Session.run(S.Session.choices[chosen].name); }

    Item {
        id: all
        anchors.fill: parent
        focus: true
        Keys.onPressed: event => {
            event.accepted = true;
            if (event.isAutoRepeat) return;
            if (event.key === Qt.Key_Escape) return S.Session.close();
            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) return root.go();
            if (event.key === Qt.Key_Left || event.key === Qt.Key_Backtab) return root.choose(root.chosen < 0 ? root.count - 1 : (root.chosen + root.count - 1) % root.count);
            if (event.key === Qt.Key_Right || event.key === Qt.Key_Tab) return root.choose((root.chosen + 1) % root.count);
            const index = S.Session.choices.findIndex(c => c.key === event.text.toUpperCase());
            if (index < 0) return;
            // Lock and sleep are harmless, so one press is enough. The rest need it twice.
            const again = root.chosen === index;
            root.choose(index);
            if (again || !S.Session.choices[index].sure) root.go();
        }
        // Opening it under a resting pointer chooses nothing.
        property var first: null

        Row {
            anchors.fill: parent
            Repeater {
                model: root.count
                Item {
                    id: strip
                    required property int index
                    readonly property var about: S.Session.choices[index]
                    readonly property bool off: about.name === "off"
                    readonly property bool open: root.chosen === index
                    readonly property color base: [Theme.bone, Theme.tile, Theme.ink, Theme.accent, Theme.ink][index]
                    readonly property color main: off ? Theme.signal : Theme.acid
                    height: root.height; clip: true
                    width: root.chosen < 0 ? root.width / root.count : open ? root.wide : root.narrow
                    Behavior on width { enabled: root.chosen >= 0 && Config.motion.enabled; NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }

                    Build {
                        id: body
                        anchors.fill: parent
                        cell: 12; enter: 340 + strip.index * 45; leave: 200 + strip.index * 30
                        from: Qt.vector2d(0, strip.index % 2 ? 1 : -1)
                        shown: root.shown

                        Rectangle { anchors.fill: parent; color: strip.base }
                        // Shutting down is always data. The others turn from data into their picture.
                        Picture {
                            // As wide as when open, so that it is uncovered rather than squeezed.
                            width: strip.off ? Math.max(root.wide, strip.width) : root.wide; height: parent.height
                            x: strip.off ? parent.width - width : 0
                            source: strip.off ? "file://" + S.Session.wall : S.Session.picture(strip.index)
                            shown: strip.off || strip.open
                            raw: strip.off; live: strip.off ? 0.3 : 0.16; cell: 6
                            light: !strip.off ? Theme.mix(Theme.accent, Theme.ink, 0.45) : strip.open ? Theme.mix(Theme.signal, Theme.ink, 0.35) : Theme.mix(Theme.tile, Theme.bone, 0.1)
                            hot: strip.off && !strip.open ? Theme.mix(Theme.tile, Theme.bone, 0.3) : Theme.bone
                            Behavior on light { ColorAnimation { duration: Theme.slow } }
                            Behavior on hot { ColorAnimation { duration: Theme.slow } }
                        }

                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            onPositionChanged: mouse => {
                                const at = mapToItem(all, mouse.x, mouse.y);
                                if (!all.first) all.first = at;
                                if (Math.abs(at.x - all.first.x) + Math.abs(at.y - all.first.y) > 6) root.choose(strip.index);
                            }
                            onClicked: { const again = strip.open; root.choose(strip.index); if (again && !strip.about.sure) root.go(); }
                        }

                        // Moving hazard stripes over the dangerous one.
                        Rectangle {
                            visible: strip.off; width: parent.width; height: 120; color: Theme.ink; clip: true
                            Repeater {
                                model: Math.ceil(root.wide / 56) + 4
                                Rectangle { required property int index; x: index * 56 - 112 + Math.floor(root.tick / 2) * 2 % 56; y: -40; width: 26; height: 200; rotation: 28; color: Theme.signal }
                            }
                        }
                        Rectangle {
                            x: 28; y: strip.off ? 150 : 34; width: 48; height: 48
                            color: strip.open ? strip.main : strip.index === 0 ? Theme.ink : Theme.bone
                            Label { anchors.centerIn: parent; role: "display"; font.pixelSize: 26; text: strip.about.key; color: !strip.open && strip.index === 0 ? Theme.bone : Theme.ink }
                        }

                        // The name up the side while closed.
                        Build {
                            width: Math.min(200, strip.width); height: root.height - 240
                            anchors.horizontalCenter: parent.horizontalCenter; y: 200
                            cell: 8; from: Qt.vector2d(0, 1); enter: 260; leave: 160
                            shown: !strip.open
                            Label {
                                anchors.centerIn: parent
                                width: parent.height; height: parent.width; rotation: -90
                                verticalAlignment: Text.AlignVCenter; elide: Text.ElideNone
                                role: "display"; font.pixelSize: Math.min(136, root.height / 8)
                                text: strip.about.title; color: Theme.on(strip.base)
                            }
                        }

                        Build {
                            id: panel
                            y: root.height - height; width: root.wide; height: 390
                            cell: 10; from: Qt.vector2d(0, 1)
                            shown: strip.open
                            Block { anchors.fill: parent; color: strip.main; topRight: 60 }
                            MouseArea { anchors.fill: parent; hoverEnabled: true } // nothing happens between the buttons
                            Label { x: 42; y: 40; width: parent.width - 120; height: 130; verticalAlignment: Text.AlignVCenter; role: "display"; font.pixelSize: 128; minimumPixelSize: 40; fontSizeMode: Text.HorizontalFit; text: strip.about.title; color: Theme.ink }
                            Label {
                                x: 42; y: 194; width: parent.width - 84; font.pixelSize: 18; color: Theme.ink
                                readonly property string windows: S.Session.windows === 1 ? "1 open window" : S.Session.windows + " open windows"
                                text: S.Session.problem !== "" ? "That did not work:" : S.Session.windows === 0 ? "Nothing is open" : strip.about.sure ? windows + " will close:" : strip.about.name === "sleep" ? "Locks first, and keeps " + windows + ":" : "Keeps " + windows + ":"
                            }
                            Label { x: 42; y: 224; width: parent.width - 84; font { pixelSize: 18; bold: true } color: Theme.ink; text: S.Session.problem || S.Session.apps }
                            component Big: Rectangle {
                                id: big
                                property string text
                                property bool strong: false
                                signal pressed()
                                readonly property bool lit: spot.containsMouse
                                height: 62; color: strong !== lit ? Theme.ink : lit ? Theme.bone : "transparent"
                                border { width: 3; color: Theme.ink }
                                Label { anchors.centerIn: parent; role: "display"; font.pixelSize: 21; text: big.text; color: big.strong !== big.lit ? strip.main : Theme.ink }
                                MouseArea { id: spot; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: big.pressed() }
                            }
                            Row {
                                x: 42; y: 278; spacing: 14
                                Big { width: 300; strong: true; text: S.Session.doing === strip.about.name ? strip.about.busy : strip.about.now; onPressed: root.go() }
                                Big { width: 224; visible: S.Session.doing === ""; text: "Cancel"; onPressed: S.Session.close() }
                            }
                            Label { anchors { right: parent.right; rightMargin: 42 } y: 300; font.pixelSize: 14; text: "Enter or Esc"; color: Theme.ink }
                        }
                    }
                }
            }
        }
    }
}
