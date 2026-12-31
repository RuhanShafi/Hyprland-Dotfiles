import QtQuick
import Quickshell
import qs.theme
import qs.config
import qs.components
import qs.services as S

// Now, the next 24 hours and three days.
Item {
    id: root
    readonly property var d: S.Weather.data
    readonly property var now: d?.current_condition[0] ?? null
    readonly property var sky: d?.weather[0].astronomy[0] ?? null
    readonly property int foot: now ? 658 : 124
    implicitHeight: foot + 68
    // Three-hour steps from the current one: { time, heat, rain }
    readonly property var steps: {
        if (!d) return [];
        const all = [];
        for (const day of d.weather) for (const h of day.hourly) {
            const [y, m, n] = day.date.split("-").map(Number);
            all.push({ time: new Date(y, m - 1, n, parseInt(h.time) / 100).getTime(), heat: +h.tempC, rain: Math.max(+h.chanceofrain, +h.chanceofsnow) });
        }
        return all.filter(s => s.time > S.Weather.now - 3 * 3600000).slice(0, 9);
    }
    readonly property real low: Math.min(...steps.map(s => s.heat))
    readonly property real high: Math.max(...steps.map(s => s.heat))
    function clock(minutes) { return Math.floor(minutes / 60) + ":" + String(minutes % 60).padStart(2, "0"); }
    function compass(point) {
        const words = { N: "north", S: "south", E: "east", W: "west" };
        return point.length === 1 ? words[point] : point.length === 2 ? words[point[0]] + "-" + words[point[1]] : point;
    }

    Label { x: 20; y: 30; width: 320; visible: root.now !== null; role: "display"; font.pixelSize: 118; text: (root.now?.temp_C ?? "") + "°" }
    Label { x: 24; y: 50; width: 640; visible: root.now === null; role: "display"; font.pixelSize: 26; text: S.Weather.failures > 0 ? "No forecast for " + S.Weather.city : "Getting the forecast" }
    Glyph { x: 356; y: 40; width: 48; height: 48; visible: root.now !== null; name: root.now ? S.Weather.iconFor(parseInt(root.now.weatherCode), S.Weather.night) : "cloud"; color: Theme.accent }
    Label { x: 418; y: 40; width: 262; role: "display"; font.pixelSize: 24; minimumPixelSize: 14; fontSizeMode: Text.HorizontalFit; text: root.now?.weatherDesc[0].value.trim() ?? "" }
    Label { x: 418; y: 72; visible: root.now !== null; text: "Feels like " + (root.now?.FeelsLikeC ?? "") + "°" }
    Label { x: 356; y: 110; width: 320; visible: root.now !== null; font.pixelSize: 14; text: S.Weather.city + (S.Weather.updated > 0 ? ", updated " + Qt.formatTime(new Date(S.Weather.updated), "H:mm") : ""); color: Theme.quiet }
    Label { x: 356; y: 134; visible: root.now !== null; font.pixelSize: 14; text: "High " + (root.d?.weather[0].maxtempC ?? "") + "°, low " + (root.d?.weather[0].mintempC ?? "") + "°" }

    Item {
        id: chart
        x: 26; y: 200; width: 648; height: 150
        visible: root.steps.length > 1
        DotChart {
            y: 24; width: 648; height: 126; color: Theme.music
            values: root.steps.map(s => 0.28 + 0.72 * (s.heat - root.low) / Math.max(1, root.high - root.low))
        }
        Repeater {
            model: root.steps.length
            Item {
                id: step
                required property int index
                readonly property var s: root.steps[index]
                readonly property real middle: index / (root.steps.length - 1) * 648
                function put(w) { return Math.max(0, Math.min(648 - w, middle - w / 2)); }
                Label { x: step.put(width); y: 24 + (1 - (0.28 + 0.72 * (step.s.heat - root.low) / Math.max(1, root.high - root.low))) * 120 - 24; role: "display"; font.pixelSize: 15; text: step.s.heat + "°" }
                Label { x: step.put(width); y: 160; font.pixelSize: 13; text: Qt.formatTime(new Date(step.s.time), "H:mm"); color: Theme.quiet }
            }
        }
    }
    Glyph { x: 24; y: 392; width: 22; height: 22; name: "rain"; visible: chart.visible }
    Row {
        x: 62; y: 393; spacing: 8
        Repeater {
            model: Math.max(0, root.steps.length - 1)
            Column {
                id: rain
                required property int index
                readonly property int chance: root.steps[index].rain
                spacing: 6
                Rectangle { width: (612 - 7 * 8) / 8; height: 18; color: Theme.tile; Rectangle { width: Math.round(parent.width * rain.chance / 100); height: 18; color: Theme.accent } }
                Label { anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: 13; text: rain.chance + "%"; color: rain.chance >= 40 ? Theme.bone : Theme.quiet }
            }
        }
    }
    Row {
        x: 24; y: 448; spacing: 10
        Repeater {
            model: root.d?.weather.length ?? 0
            Rectangle {
                id: day
                required property int index
                readonly property var w: root.d.weather[index]
                readonly property var noon: w.hourly[4]
                readonly property int rain: Math.max(...w.hourly.map(h => +h.chanceofrain))
                readonly property color front: index === 0 ? Theme.ink : Theme.bone
                width: (652 - 20) / 3; height: 122; color: index === 0 ? Theme.bone : Theme.tile
                Label { x: 14; y: 14; role: "display"; font.pixelSize: 15; color: day.front; text: { const [y, m, n] = day.w.date.split("-").map(Number); return day.index === 0 ? "Today" : Qt.formatDate(new Date(y, m - 1, n), "dddd"); } }
                Glyph { anchors { right: parent.right; rightMargin: 14 } y: 12; width: 28; height: 28; name: S.Weather.iconFor(parseInt(day.noon.weatherCode), false); color: day.front }
                Label { id: top; x: 13; y: 44; role: "display"; font.pixelSize: 34; color: day.front; text: day.w.maxtempC + "°" }
                Label { x: top.x + top.width + 14; y: 60; role: "display"; font.pixelSize: 18; color: day.index === 0 ? Theme.dim : Theme.quiet; text: day.w.mintempC + "°" }
                Label { x: 14; y: 95; width: parent.width - 24; font.pixelSize: 13; color: day.index === 0 ? Theme.dim : Theme.quiet; text: day.rain >= 10 ? day.rain + "% chance of rain" : "No rain expected" }
            }
        }
    }
    component Fact: Item {
        property string icon
        property string big
        property string words
        width: 163; height: 48
        Glyph { width: 24; height: 24; name: parent.icon }
        Label { x: 34; y: 1; role: "display"; font.pixelSize: 17; text: parent.big }
        Label { x: 34; y: 27; width: 130; font.pixelSize: 13; text: parent.words; color: Theme.quiet }
    }
    Row {
        x: 24; y: 592; visible: root.now !== null
        readonly property int rise: root.sky ? S.Weather.clock(root.sky.sunrise) : 0
        readonly property int fall: root.sky ? S.Weather.clock(root.sky.sunset) : 0
        readonly property int minutes: { const t = new Date(S.Weather.now); return t.getHours() * 60 + t.getMinutes(); }
        function until(at) { const m = at - minutes; return m <= 0 ? "" : m < 60 ? " in " + m + " min" : m < 720 ? " in " + Math.round(m / 60) + " h" : ""; }
        Fact { icon: "wind"; big: (root.now?.windspeedKmph ?? "") + " km/h"; words: root.now ? "From " + root.compass(root.now.winddir16Point) : "" }
        Fact { icon: "humidity"; big: (root.now?.humidity ?? "") + "%"; words: "Humidity" }
        Fact { icon: "sun"; big: root.clock(parent.rise); words: "Sunrise" + parent.until(parent.rise) }
        Fact { icon: "clear-night"; big: root.clock(parent.fall); words: "Sunset" + parent.until(parent.fall) }
    }
    Rectangle { x: 24; y: root.foot; width: root.width - 48; height: 1; color: Theme.line }

    property bool editing: false
    Press { x: 16; y: root.foot + 16; visible: !root.editing; base: Theme.ink; text: "Change city"; onPressed: { root.editing = true; city.text = ""; city.forceActiveFocus(); } }
    Press { x: 160; y: root.foot + 16; visible: !root.editing && (!S.Weather.fresh || S.Weather.failures > 0); text: "Try again"; onPressed: S.Weather.refresh() }
    Label { anchors { right: parent.right; rightMargin: 24 } y: root.foot + 24; visible: !root.editing; font.pixelSize: 14; text: S.Weather.failures > 0 ? "wttr.in did not answer" : "From wttr.in, checked hourly"; color: Theme.quiet }
    Rectangle {
        x: 24; y: root.foot + 14; width: 460; height: 38; visible: root.editing; color: Theme.tile; border { color: Theme.acid; width: 2 }
        Label { x: 12; anchors.verticalCenter: parent.verticalCenter; visible: city.text === ""; text: "City or town, then Enter"; color: Theme.quiet }
        TextInput {
            id: city
            anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
            verticalAlignment: TextInput.AlignVCenter; clip: true; maximumLength: 60
            font { family: Theme.mono; pixelSize: 15; bold: true } color: Theme.bone; selectionColor: Theme.acid; selectedTextColor: Theme.ink
            function save() { if (text.trim() !== "") Config.set("weather.city", text.trim()); root.editing = false; }
            onAccepted: save()
            Keys.onEscapePressed: root.editing = false
        }
    }
    Press { x: 494; y: root.foot + 14; height: 38; visible: root.editing; text: "Save"; selected: true; onPressed: city.save() }
    Press { x: 568; y: root.foot + 14; height: 38; visible: root.editing; text: "Cancel"; onPressed: root.editing = false }
}
