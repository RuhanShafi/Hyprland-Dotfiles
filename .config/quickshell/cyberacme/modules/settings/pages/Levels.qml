import QtQuick
import qs.theme
import qs.config
import qs.components
import qs.modules.settings
import qs.services as S

Item {
    id: root
    readonly property real tall: 1416
    property real start: 0             // how far down it opens
    signal go(real y)
    Component.onCompleted: { const aim = S.Settings.aim; S.Settings.aim = ""; if (/^(servers|bluetooth)\./.test(aim)) start = 976; }
    property date now: new Date()
    Timer { interval: 30000; running: true; repeat: true; onTriggered: root.now = new Date() }
    readonly property int minute: now.getHours() * 60 + now.getMinutes()

    Item {
        width: 1460; height: 330
        Title { font.pixelSize: 30; text: "Night light" }
        Title { anchors.right: parent.right; font.pixelSize: 30; text: root.from + " to " + root.to; color: Theme.accent }
        // Changed only once you let go.
        Cells {
            id: day
            y: 56; width: 1460; height: 130; count: 96
            readonly property int from: S.Settings.minute(root.from)
            readonly property int to: S.Settings.minute(root.to)
            function warm(at) { return from < to ? at >= from && at < to : at >= from || at < to; }
            tint: i => Math.floor(root.minute / 15) === i ? Theme.acid : warm(i * 15) ? Theme.mix(Theme.accent, "#FF9A3D", 0.45) : i % 4 === 0 ? Theme.steel : Theme.dim
        }
        Repeater { model: [[root.from, "Starts"], [root.to, "Ends"]]; Rectangle { required property var modelData; x: S.Settings.minute(modelData[0]) / 1440 * 1463 - 3; y: 46; width: 4; height: 150; color: Theme.bone } }
        MouseArea {
            y: 46; width: 1460; height: 150; cursorShape: Qt.SizeHorCursor
            property bool first: true
            function minute(x) { return Math.max(0, Math.min(95, Math.round(x / 1460 * 96))) * 15; }
            function away(a, b) { const d = Math.abs(a - b); return Math.min(d, 1440 - d); }
            function pull(x) { const at = minute(x), other = first ? day.to : day.from; if (away(at, other) < 60) return; if (first) root.pullFrom = S.Settings.clock(at); else root.pullTo = S.Settings.clock(at); }
            onPressed: mouse => { const at = minute(mouse.x); first = away(at, day.from) <= away(at, day.to); pull(mouse.x); }
            onPositionChanged: mouse => pull(mouse.x)
            onReleased: { if (root.pullFrom) S.Settings.set("night.from", root.pullFrom); if (root.pullTo) S.Settings.set("night.to", root.pullTo); root.pullFrom = root.pullTo = ""; }
            onCanceled: root.pullFrom = root.pullTo = ""
        }
        Repeater { model: 8; Small { required property int index; x: index * 182.5; y: 202; text: index * 3 + ":00" } }
        Title { x: Math.min(1400, root.minute / 1440 * 1460); y: 224; font.pixelSize: 16; text: "Now"; color: Theme.acid }
        Option { y: 252; path: "night.temperature"; span: 0.62; room: 110 }
    }
    property string pullFrom: ""
    property string pullTo: ""
    readonly property string from: pullFrom || Config.night.from
    readonly property string to: pullTo || Config.night.to

    Item {
        id: battery
        y: 366; width: 1460; height: 220
        readonly property int warn: Config.battery.warn
        readonly property int low: Config.battery.critical
        Title { font.pixelSize: 30; text: "Battery" }
        Row {
            visible: S.BatteryDetails.limitPossible
            anchors.right: parent.right; y: 2; spacing: 14
            Small { y: 6; font.pixelSize: 15; color: S.BatteryDetails.problem ? Theme.signal : Theme.bone; text: S.BatteryDetails.problem || "Stop charging at 80%, so it lasts more years" }
            Switch { on: S.BatteryDetails.limited; onToggled: on => S.BatteryDetails.setLimit(on) }
        }
        Cells { y: 52; width: 1460; height: 84; count: 100; tint: i => i < battery.low ? Theme.signal : i < battery.warn ? Theme.accent : i < S.Power.percent ? Theme.bone : Theme.dim }
        Repeater {
            model: [[battery.low, "Critical", Theme.signal], [battery.warn, "Low", Theme.accent]].concat(S.Power.present && S.Power.percent > battery.warn ? [[S.Power.percent, "Now", Theme.bone]] : [], S.BatteryDetails.limited ? [[80, "Stops charging", Theme.acid]] : [])
            Item { id: mark; required property var modelData; x: 14.63 * modelData[0]; y: 40; Rectangle { x: -3; width: 4; height: 118; color: mark.modelData[2] } Title { x: 8; y: 104; font.pixelSize: 26; text: mark.modelData[0]; color: mark.modelData[2] } Small { x: 8; y: 136; text: mark.modelData[1] } }
        }
        MouseArea {
            y: 40; width: 1460 * 0.6; height: 110; cursorShape: Qt.SizeHorCursor
            property bool first: true
            function pull(x) {
                const at = Math.round(x / 14.63);
                if (first) S.Settings.set("battery.critical", Math.max(5, Math.min(battery.warn - 5, at))); else S.Settings.set("battery.warn", Math.max(battery.low + 5, Math.min(50, at)));
            }
            onPressed: mouse => { const at = mouse.x / 14.63; first = Math.abs(at - battery.low) < Math.abs(at - battery.warn); }
            onPositionChanged: mouse => pull(mouse.x)
        }
    }
    Column {
        y: 612; width: 690
        Option { path: "volume.step" }
        Option { path: "volume.sound" }
        Option { path: "brightness.step" }
        Option { path: "brightness.min" }
        Line {
            visible: S.KeyboardLight.present; name: "Keyboard light"; note: "Right now"
            SegmentBar { x: 690 - 88 - width; anchors.verticalCenter: parent.verticalCenter; width: 317; height: 20; count: S.KeyboardLight.max; step: 1 / Math.max(1, S.KeyboardLight.max); value: S.KeyboardLight.level / Math.max(1, S.KeyboardLight.max); editable: true; onMoved: share => { const by = Math.round(share * S.KeyboardLight.max) - S.KeyboardLight.level; if (by !== 0) S.KeyboardLight.step(by); } }
            Title { anchors { right: parent.right; verticalCenter: parent.verticalCenter } font.pixelSize: 22; text: S.KeyboardLight.level || "Off" }
        }
    }
    Column {
        x: 770; y: 612; width: 690
        Option { path: "temperature.critical" }
        Line {
            id: weather
            path: "weather.city"
            note: S.Weather.fresh ? S.Weather.degrees + "\u00b0 and " + S.Weather.words.toLowerCase() + " there now" : "Checking"
            Rectangle {
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                width: 317; height: 42; color: Theme.bone; border { width: 3; color: city.activeFocus ? Theme.acid : Theme.bone }
                TextInput {
                    id: city
                    anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
                    verticalAlignment: TextInput.AlignVCenter; clip: true; maximumLength: 60; activeFocusOnTab: true; selectByMouse: true
                    font { family: Theme.mono; pixelSize: 16; bold: true } color: Theme.ink; selectionColor: Theme.acid; selectedTextColor: Theme.ink
                    text: Config.weather.city
                    function keep() { const next = text.trim(); if (next !== "") S.Settings.set("weather.city", next); text = Qt.binding(() => Config.weather.city); }
                    onAccepted: { keep(); focus = false; }
                    onActiveFocusChanged: if (!activeFocus && text !== Config.weather.city) keep()
                    Keys.onEscapePressed: { text = Qt.binding(() => Config.weather.city); focus = false; }
                }
            }
        }
        Small { topPadding: 14; text: "Press Enter to look up another town or city" }
    }

    // ---- Servers, and batteries of Bluetooth devices
    Title { y: 1000; font.pixelSize: 30; text: "Servers and devices" }
    component Words: Line {
        id: words
        Rectangle {
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            width: 317; height: 42; color: Theme.bone; border { width: 3; color: input.activeFocus ? Theme.acid : Theme.bone }
            TextInput {
                id: input
                anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
                verticalAlignment: TextInput.AlignVCenter; clip: true; maximumLength: 200; activeFocusOnTab: true; selectByMouse: true
                font { family: Theme.mono; pixelSize: 16; bold: true } color: Theme.ink; selectionColor: Theme.acid; selectedTextColor: Theme.ink
                text: Config.value(words.path)
                function back() { text = Qt.binding(() => Config.value(words.path)); }
                function keep() { S.Settings.set(words.path, S.Servers.words(text).join(" ")); back(); }
                onAccepted: { keep(); focus = false; }
                onActiveFocusChanged: if (!activeFocus && text !== Config.value(words.path)) keep()
                Keys.onEscapePressed: { back(); focus = false; }
            }
        }
    }
    Column {
        y: 1054; width: 690
        Option { path: "servers.local" }
        Option { path: "servers.docker" }
        Option { path: "servers.services" }
        Option { path: "servers.count" }
        Words { path: "servers.units" }
    }
    Column {
        x: 770; y: 1054; width: 690
        Option { path: "servers.alert" }
        Option { path: "servers.hide" }
        Words { path: "servers.ignore" }
        Option { path: "bluetooth.battery" }
    }
}
