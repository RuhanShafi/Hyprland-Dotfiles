import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import qs.theme
import qs.config
import qs.components
import qs.services as S

// The one on-screen display. It comes from the edge of the screen: out from under the vertical bar, or, over a
// full-screen app, where there is no bar, from the very edge.
PanelWindow {
    id: root
    readonly property string kind: S.Osd.kind
    readonly property var about: S.Osd.data
    readonly property bool low: kind === "low"
    // Grey when the thing shown is off.
    readonly property bool off: {
        switch (kind) {
        case "volume": case "output": return S.Audio.muted;
        case "microphone": return S.Microphone.muted;
        case "keyboard": return S.KeyboardLight.level === 0;
        case "awake": return !S.Awake.on;
        case "silenced": return !S.Notifications.silenced;
        case "night": return !S.NightLight.on;
        case "caps": return !S.Caps.on;
        case "charger": return !S.Power.plugged;
        case "device": case "network": return !about.on;
        }
        return false;
    }
    readonly property color main: low ? Theme.signal : off ? Theme.dim : kind === "charger" ? Theme.acid : Theme.accent
    readonly property color front: low ? Theme.ink : off ? Theme.quiet : Theme.bone
    readonly property color soft: low ? Theme.ink : Theme.quiet

    WlrLayershell.namespace: "cyberacme:osd"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    readonly property bool far: S.Sides.of(S.Osd.screen, "rail") === "right"
    anchors { left: !far; right: far; bottom: true }
    readonly property int bar: S.Osd.full || !S.Bars.needed(S.Osd.screen) ? 0 : S.Sides.size(S.Osd.screen, "rail")
    margins { left: far ? 0 : bar; right: far ? bar : 0 }
    // Above any notifications.
    margins.bottom: S.Notifications.screen === S.Osd.screen && S.Notifications.stack > 0 ? Math.max(160, S.Notifications.stack + 2 * Theme.gap) : 160
    implicitWidth: 594; implicitHeight: 102
    color: "transparent"
    visible: S.Osd.open || !slide.gone
    mask: Region { item: S.Osd.clickable && S.Osd.open ? slide : null }

    // A different display in the same place rebuilds itself.
    onKindChanged: if (S.Osd.open) slide.again()

    Build {
        id: slide
        width: 594; height: 102; from: Qt.vector2d(root.far ? 1 : -1, 0)
        shown: S.Osd.open && root.backingWindowVisible

        Block { anchors.fill: parent; color: root.low ? Theme.signal : Theme.ink; outline: root.main; topRight: 30; flipX: root.far }
        Rectangle { x: root.far ? 546 : 0; width: 48; height: parent.height; color: root.main }
        Glyph { x: root.far ? 558 : 12; y: 39; width: 24; height: 24; name: root.icon; color: root.off ? Theme.bone : Theme.on(root.main) }
        Loader {
            x: root.far ? 0 : 48; width: parent.width - 48; height: parent.height
            sourceComponent: ({ level: level, toggle: toggle, event: event })[S.Osd.style] ?? null
        }
        MouseArea {
            anchors.fill: parent; enabled: S.Osd.clickable; cursorShape: Qt.PointingHandCursor
            onClicked: {
                if (root.kind === "screenshot") Quickshell.execDetached(["xdg-open", root.about.file]);
                S.Osd.dismiss();
            }
        }
    }

    readonly property string icon: {
        switch (kind) {
        case "volume": case "output": return off ? "volume-muted" : "volume";
        case "microphone": return off ? "microphone-off" : "microphone";
        case "brightness": return "brightness";
        case "keyboard": return "keyboard";
        case "awake": return "awake";
        case "silenced": return off ? "bell" : "bell-off";
        case "night": return "night-light";
        case "power": return "power-mode";
        case "caps": return "caps-lock";
        case "charger": return off ? "battery" : "charging";
        case "battery": case "low": return "battery";
        case "device": return deviceIcon(about.icon ?? "");
        case "network": return !about.on ? "wifi-off" : S.Network.isWired ? "ethernet" : "wifi";
        case "screenshot": return "camera";
        case "preset": return "arrange";
        case "opacity": return "opacity";
        }
        return "";
    }
    function deviceIcon(name) {
        if (name.includes("headset") || name.includes("headphone") || name.startsWith("audio")) return "headphones";
        if (name.includes("mouse")) return "mouse";
        if (name.includes("keyboard")) return "keyboard";
        return name.includes("gaming") ? "controller" : "bluetooth";
    }
    function duration(seconds) {
        const minutes = Math.round(seconds / 60);
        return minutes < 60 ? minutes + " min" : Math.floor(minutes / 60) + " h " + (minutes % 60 ? minutes % 60 + " min" : "");
    }

    // A big number and a picture of it.
    Component {
        id: level
        Item {
            id: levelBox
            readonly property int number: ({ brightness: S.Brightness.percent, keyboard: S.KeyboardLight.level, microphone: S.Microphone.percent, opacity: root.about.level })[root.kind] ?? S.Audio.percent
            readonly property string caption: ({ brightness: "Laptop screen", keyboard: "Keyboard light", microphone: root.off ? "Microphone off" : "Microphone", opacity: root.about.name })[root.kind]
                ?? (root.off ? "Muted" : S.Audio.sink?.description || "Speakers")
            readonly property string note: ({ brightness: "", keyboard: "of " + S.KeyboardLight.max, microphone: root.off ? "" : "Live level", opacity: root.about.level >= 100 ? "Solid" : root.about.level <= 20 ? "As faint as it gets" : "How solid" })[root.kind] ?? (S.Audio.percent > 100 ? "Boosted" : "")
            Label { x: 20; anchors.verticalCenter: parent.verticalCenter; anchors.verticalCenterOffset: 4; role: "display"; font.pixelSize: 68; text: levelBox.number; color: root.front }
            Loader {
                x: 224; y: 12; width: 298; height: 60
                sourceComponent: ({ brightness: field, keyboard: steps, microphone: voice, opacity: veil })[root.kind] ?? ruler
            }
            Label { x: 224; y: 76; width: 298 - noteText.width - 12; font.pixelSize: 14; text: levelBox.caption; color: Theme.quiet }
            Label { id: noteText; anchors { right: parent.right; rightMargin: 24 } y: 76; font.pixelSize: 14; text: levelBox.note; color: Theme.quiet }
        }
    }
    Component { id: ruler; Ruler { value: S.Audio.percent / 100; active: !root.off } }
    Component {
        id: field
        Item {
            ShaderEffect {
                y: 6; width: 294; height: 48
                property vector2d cells: Qt.vector2d(49, 8)
                property real value: S.Brightness.percent / 100
                property color light: Theme.bone
                property color dark: Theme.dim
                fragmentShader: Qt.resolvedUrl("../../theme/shaders/density.frag.qsb")
            }
            Rectangle { x: Math.round(S.Brightness.percent / 100 * 289); width: 5; height: 60; color: Theme.acid }
        }
    }
    // From see-through to solid: each step covers the squares behind it a little more.
    Component {
        id: veil
        Item {
            Repeater {
                model: 17
                Item {
                    id: pane
                    required property int index
                    readonly property int level: 20 + index * 5
                    readonly property bool lit: level <= (root.about.level ?? 0)
                    x: Math.round(index * 17.6); y: 10; width: 15; height: 45; clip: true
                    Repeater { model: 27; Rectangle { required property int index; x: index % 3 * 5; y: Math.floor(index / 3) * 5; width: 5; height: 5; color: index % 2 ? Theme.ink : pane.lit ? Theme.steel : Theme.dim } }
                    Rectangle { anchors.fill: parent; visible: pane.lit; color: Theme.bone; opacity: pane.level / 100 }
                }
            }
            Rectangle { x: Math.round(((root.about.level ?? 20) - 20) / 5 * 17.6) + 5; y: 2; width: 5; height: 58; color: Theme.acid }
        }
    }
    component Choice: Rectangle {
        property alias text: words.text
        property bool lit
        property color litColor: Theme.bone
        height: 48; color: lit ? litColor : Theme.tile
        Label { id: words; anchors.centerIn: parent; font { bold: true; pixelSize: 14 } color: parent.lit ? Theme.ink : Theme.quiet }
    }
    Component {
        id: steps
        Row {
            y: 6; spacing: 8
            Repeater {
                model: S.KeyboardLight.max
                Choice {
                    required property int index
                    y: 6; width: (298 - 8 * (S.KeyboardLight.max - 1)) / S.KeyboardLight.max; lit: index < S.KeyboardLight.level
                    text: S.KeyboardLight.max === 3 ? ["Low", "Medium", "High"][index] : index + 1
                }
            }
        }
    }
    Component {
        id: voice
        Item {
            id: voiceBox
            property var peaks: []
            Component.onCompleted: S.Microphone.listening = true
            Component.onDestruction: S.Microphone.listening = false
            Timer { interval: 60; repeat: true; running: !root.off; onTriggered: voiceBox.peaks = [...voiceBox.peaks, S.Microphone.peak].slice(-25) }
            Repeater {
                model: 25
                Rectangle {
                    required property int index
                    readonly property real peak: root.off ? 0 : voiceBox.peaks[voiceBox.peaks.length - 25 + index] ?? 0
                    x: index * 12; width: 7; height: Math.max(6, Math.min(1, Math.sqrt(peak)) * 52); y: 30 - height / 2
                    color: root.off ? Theme.dim : Theme.bone
                }
            }
        }
    }

    component Heading: Label { x: 21; y: 18; role: "display"; font.pixelSize: 36; color: root.front }
    component Detail: Label { x: 22; y: 67; color: root.soft }

    // Something that is on or off.
    Component {
        id: toggle
        Item {
            id: toggleBox
            readonly property int waiting: S.Notifications.count
            readonly property var words: ({
                awake: root.off ? ["Sleep on", "Screen turns off as usual"] : ["Awake", "Screen stays on until you stop it"],
                silenced: root.off ? ["Alerts on", waiting ? waiting + " waiting" : "Nothing waiting"] : ["Silenced", waiting ? "Notifications wait. " + waiting + " so far." : "Notifications wait"],
                night: root.off ? ["Day", S.NightLight.until ? "Normal until " + S.NightLight.until : "Normal colours"] : ["Night", S.NightLight.until ? "Warm until " + S.NightLight.until : "Warm colours"],
                caps: root.off ? ["Caps off", "Typing normally"] : ["Caps lock", "Typing in capitals"],
                power: ["Power", ""]
            })[root.kind] ?? ["", ""]
            Heading { y: root.kind === "power" ? 30 : 18; text: toggleBox.words[0] }
            Detail { text: toggleBox.words[1] }
            Switch {
                visible: ["awake", "silenced", "caps"].includes(root.kind)
                anchors { right: parent.right; rightMargin: 26; verticalCenter: parent.verticalCenter }
                scale: 1.6; transformOrigin: Item.Right; on: !root.off; activeFocusOnTab: false
            }
            // A day from midnight to midnight, warm hours in the wallpaper's second colour.
            Item {
                visible: root.kind === "night"
                x: 282; y: 30; width: 238; height: 42
                Repeater {
                    model: 24
                    Rectangle { required property int index; x: index * 10; width: 7; height: 42; color: S.NightLight.warmAt(index * 60 + 30) ? Theme.music : Theme.dim }
                }
                Rectangle { readonly property var now: { S.Osd.open; return new Date(); } x: Math.round((now.getHours() + now.getMinutes() / 60) * 10) - 2; y: -6; width: 4; height: 54; color: Theme.acid }
            }
            Row {
                visible: root.kind === "power"
                x: 224; y: 27; spacing: 4
                Repeater {
                    model: S.PowerMode.names
                    Choice { required property string modelData; required property int index; width: 97; text: modelData; lit: index === S.PowerMode.current; litColor: Theme.acid }
                }
            }
        }
    }

    // Something that happened.
    Component {
        id: event
        Item {
            id: eventBox
            readonly property real lasts: S.Power.device?.timeToEmpty ?? 0
            readonly property real fill: S.Power.device?.timeToFull ?? 0
            readonly property string time: lasts > 0 ? "About " + root.duration(lasts) + "." : ""
            readonly property bool cell: ["charger", "battery", "low"].includes(root.kind)
            readonly property var words: ({
                charger: root.off ? ["Unplugged", S.Power.percent + "%" + (lasts > 0 ? ", " + root.duration(lasts) + " left" : "")]
                    : ["Charging", S.Power.percent + "%" + (fill > 0 ? ", full in " + root.duration(fill) : "")],
                battery: [S.Power.percent + "% left", time || "Running on battery"],
                low: [S.Power.percent + "% left", (time + " Plug in soon.").trim()],
                device: [root.about.name, root.off ? "Disconnected" : "Connected" + (root.about.level >= 0 ? ", " + Math.round(root.about.level * 100) + "% charged" : "")],
                network: root.off ? ["Offline", root.about.name ? "Lost " + root.about.name : "No connection"] : [root.about.name || "Online", S.Network.isWired ? "Connected by cable" : "Connected, signal " + S.Network.signal + "%"],
                preset: [root.about.name ?? "", "These bars are in use now"],
                screenshot: ["Saved", "Click to open the screenshot"]
            })[root.kind] ?? ["", ""]
            Heading { width: 500 - (eventBox.cell ? 190 : root.kind === "device" ? 110 : 150); text: eventBox.words[0] }
            Detail { width: 500 - (root.kind === "screenshot" ? 170 : eventBox.cell ? 190 : 150); text: eventBox.words[1] }
            Rectangle { // hazard stripes
                visible: root.low; x: 348; y: 3; width: 150; height: 22; color: "transparent"; clip: true
                Repeater { model: 12; Rectangle { required property int index; x: index * 15 - 10; y: -8; width: 7; height: 40; rotation: 35; color: Theme.ink } }
            }
            BatteryCell {
                visible: eventBox.cell; x: 348; y: root.low ? 34 : 24
                level: S.Power.level; color: root.low ? Theme.ink : Theme.bone; empty: root.low ? Theme.mix(Theme.signal, Theme.ink, 0.3) : Theme.dim
            }
            BatteryCell {
                visible: root.kind === "device" && root.about.on === true && root.about.level >= 0
                x: 428; y: 24; width: 82; height: 54; count: 5; level: root.about.level ?? 0
            }
            Item {
                visible: root.kind === "network" && !(root.about.on && S.Network.isWired); x: 392; y: 26
                Repeater {
                    model: 8
                    Rectangle {
                        required property int index
                        x: index * 16; width: 11; height: 7 + index * 6.2; y: 50 - height
                        color: root.about.on && index < Math.max(1, Math.round(S.Network.signal / 100 * 8)) ? Theme.bone : Theme.dim
                    }
                }
            }
            Rectangle {
                visible: root.kind === "screenshot"; x: 345; y: 10; width: 146; height: 82; color: Theme.bone
                Picture {
                    anchors { fill: parent; margins: 2 }
                    source: root.kind === "screenshot" ? "file://" + root.about.file : ""
                    detail: Qt.size(284, 156)
                }
            }
        }
    }
}
