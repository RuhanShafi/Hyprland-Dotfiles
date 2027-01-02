import QtQuick
import Quickshell
import qs.theme
import qs.config
import qs.components
import qs.services as S

// Now, the next 24 hours and three days.
Sections {
    id: root
    name: "weather"
    parts: ({ now: current, hours: hours, rain: rain, days: days, facts: facts, city: place })
    gone: now ? ({}) : ({ hours: "Shows once there is a forecast", rain: "Shows once there is a forecast", days: "Shows once there is a forecast", facts: "Shows once there is a forecast" })
    readonly property var d: S.Weather.data
    readonly property var now: d?.current_condition[0] ?? null
    readonly property var sky: d?.weather[0].astronomy[0] ?? null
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

    Component {
        id: current
        Item {
            id: box
            readonly property bool slim: width < 560
            readonly property real tx: slim ? 0 : 332
            readonly property real ty: slim ? 132 : 10
            implicitHeight: root.now === null ? (slim ? 110 : 70) : slim ? 254 : 125
            Label { x: -4; width: box.slim ? box.width : 320; visible: root.now !== null; role: "display"; font.pixelSize: 118; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 60; text: (root.now?.temp_C ?? "") + "°" }
            Label { y: 20; width: box.width; wrapMode: Text.WordWrap; visible: root.now === null; role: "display"; font.pixelSize: 26; text: S.Weather.failures > 0 ? "No forecast for " + S.Weather.city : "Getting the forecast" }
            Glyph { x: box.tx; y: box.ty; width: 48; height: 48; visible: root.now !== null; name: root.now ? S.Weather.iconFor(parseInt(root.now.weatherCode), S.Weather.night) : "cloud"; color: Theme.accent }
            Label { x: box.tx + 62; y: box.ty; width: box.width - x; role: "display"; font.pixelSize: 24; minimumPixelSize: 14; fontSizeMode: Text.HorizontalFit; text: root.now?.weatherDesc[0].value.trim() ?? "" }
            Label { x: box.tx + 62; y: box.ty + 32; width: box.width - x; visible: root.now !== null; text: "Feels like " + (root.now?.FeelsLikeC ?? "") + "°" }
            Label { x: box.tx; y: box.ty + 70; width: box.width - x; visible: root.now !== null; font.pixelSize: 14; text: S.Weather.city + (S.Weather.updated > 0 ? ", updated " + Qt.formatTime(new Date(S.Weather.updated), "H:mm") : ""); color: Theme.quiet }
            Label { x: box.tx; y: box.ty + 94; visible: root.now !== null; font.pixelSize: 14; text: "High " + (root.d?.weather[0].maxtempC ?? "") + "°, low " + (root.d?.weather[0].mintempC ?? "") + "°" }
        }
    }
    // Some of the words make way when there is no room for all of them.
    Component {
        id: hours
        Item {
            id: box
            readonly property int every: width > 480 ? 1 : 2
            implicitHeight: 178
            DotChart {
                y: 24; width: box.width; height: 126; color: Theme.music
                values: root.steps.map(s => 0.28 + 0.72 * (s.heat - root.low) / Math.max(1, root.high - root.low))
            }
            Repeater {
                model: root.steps.length
                Item {
                    id: step
                    required property int index
                    readonly property var s: root.steps[index] ?? { heat: 0, time: 0 }
                    readonly property real middle: index / Math.max(1, root.steps.length - 1) * box.width
                    visible: index % box.every === 0
                    function put(w) { return Math.max(0, Math.min(box.width - w, middle - w / 2)); }
                    Label { x: step.put(width); y: 24 + (1 - (0.28 + 0.72 * (step.s.heat - root.low) / Math.max(1, root.high - root.low))) * 120 - 24; role: "display"; font.pixelSize: 15; text: step.s.heat + "°" }
                    Label { x: step.put(width); y: 160; font.pixelSize: 13; text: Qt.formatTime(new Date(step.s.time), "H:mm"); color: Theme.quiet }
                }
            }
        }
    }
    Component {
        id: rain
        Item {
            id: box
            readonly property int many: Math.max(0, root.steps.length - 1)
            implicitHeight: 42
            Glyph { width: 22; height: 22; name: "rain" }
            Row {
                x: 38; y: 1; spacing: box.width > 480 ? 8 : 5
                Repeater {
                    model: box.many
                    Column {
                        id: drop
                        required property int index
                        readonly property int chance: root.steps[index]?.rain ?? 0
                        spacing: 6
                        Rectangle { width: (box.width - 40 - (box.many - 1) * parent.parent.spacing) / box.many; height: 18; color: Theme.tile; Rectangle { width: Math.round(parent.width * drop.chance / 100); height: 18; color: Theme.accent } }
                        Label { anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: 13; text: drop.chance + "%"; color: drop.chance >= 40 ? Theme.bone : Theme.quiet }
                    }
                }
            }
        }
    }
    Component {
        id: days
        Item {
            id: box
            readonly property int across: width > 540 ? 3 : 1
            implicitHeight: grid.height
            Grid {
                id: grid
                spacing: 10; columns: box.across
                Repeater {
                    model: root.d?.weather.length ?? 0
                    Rectangle {
                        id: day
                        required property int index
                        readonly property var w: root.d?.weather[index]
                        readonly property var noon: w.hourly[4]
                        readonly property int rain: Math.max(...w.hourly.map(h => +h.chanceofrain))
                        readonly property color front: index === 0 ? Theme.ink : Theme.bone
                        width: (box.width - 10 * (box.across - 1)) / box.across; height: 122; color: index === 0 ? Theme.bone : Theme.tile
                        Label { x: 14; y: 14; role: "display"; font.pixelSize: 15; color: day.front; text: { const [y, m, n] = day.w.date.split("-").map(Number); return day.index === 0 ? "Today" : Qt.formatDate(new Date(y, m - 1, n), "dddd"); } }
                        Glyph { anchors { right: parent.right; rightMargin: 14 } y: 12; width: 28; height: 28; name: S.Weather.iconFor(parseInt(day.noon.weatherCode), false); color: day.front }
                        Label { id: top; x: 13; y: 44; role: "display"; font.pixelSize: 34; color: day.front; text: day.w.maxtempC + "°" }
                        Label { x: top.x + top.width + 14; y: 60; role: "display"; font.pixelSize: 18; color: day.index === 0 ? Theme.dim : Theme.quiet; text: day.w.mintempC + "°" }
                        Label { x: 14; y: 95; width: parent.width - 24; font.pixelSize: 13; color: day.index === 0 ? Theme.dim : Theme.quiet; text: day.rain >= 10 ? day.rain + "% chance of rain" : "No rain expected" }
                    }
                }
            }
        }
    }
    component Fact: Item {
        property string icon
        property string big
        property string words
        height: 46
        Glyph { width: 24; height: 24; name: parent.icon }
        Label { x: 34; y: 1; role: "display"; font.pixelSize: 17; text: parent.big }
        Label { x: 34; y: 27; width: parent.width - 34; font.pixelSize: 13; text: parent.words; color: Theme.quiet }
    }
    Component {
        id: facts
        Item {
            implicitHeight: grid.height
            Grid {
                id: grid
                readonly property int across: parent.width > 600 ? 4 : parent.width > 300 ? 2 : 1
                readonly property real one: parent.width / across
                columns: across; rowSpacing: 16
                readonly property int rise: root.sky ? S.Weather.clock(root.sky.sunrise) : 0
                readonly property int fall: root.sky ? S.Weather.clock(root.sky.sunset) : 0
                readonly property int minutes: { const t = new Date(S.Weather.now); return t.getHours() * 60 + t.getMinutes(); }
                function until(at) { const m = at - minutes; return m <= 0 ? "" : m < 60 ? " in " + m + " min" : m < 720 ? " in " + Math.round(m / 60) + " h" : ""; }
                Fact { width: grid.one; icon: "wind"; big: (root.now?.windspeedKmph ?? "") + " km/h"; words: root.now ? "From " + root.compass(root.now.winddir16Point) : "" }
                Fact { width: grid.one; icon: "humidity"; big: (root.now?.humidity ?? "") + "%"; words: "Humidity" }
                Fact { width: grid.one; icon: "sun"; big: root.clock(parent.rise); words: "Sunrise" + parent.until(parent.rise) }
                Fact { width: grid.one; icon: "clear-night"; big: root.clock(parent.fall); words: "Sunset" + parent.until(parent.fall) }
            }
        }
    }
    Component {
        id: place
        Item {
            id: box
            implicitHeight: 38
            property bool editing: false
            Press { x: box.width > 440 ? -8 : 0; y: 2; visible: !box.editing; base: Theme.ink; text: "Change city"; onPressed: { box.editing = true; city.text = ""; city.forceActiveFocus(); } }
            Press { x: box.width > 440 ? 136 : 130; y: 2; visible: !box.editing && (!S.Weather.fresh || S.Weather.failures > 0); text: "Try again"; onPressed: S.Weather.refresh() }
            Label { anchors.right: parent.right; y: 10; visible: !box.editing && box.width > 440; font.pixelSize: 14; text: S.Weather.failures > 0 ? "wttr.in did not answer" : "From wttr.in, checked hourly"; color: Theme.quiet }
            Rectangle {
                width: box.width - 168; height: 38; visible: box.editing; color: Theme.tile; border { color: Theme.acid; width: 2 }
                Label { x: 12; anchors.verticalCenter: parent.verticalCenter; visible: city.text === ""; text: "City or town, then Enter"; color: Theme.quiet }
                TextInput {
                    id: city
                    anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                    verticalAlignment: TextInput.AlignVCenter; clip: true; maximumLength: 60
                    font { family: Theme.mono; pixelSize: 15; bold: true } color: Theme.bone; selectionColor: Theme.acid; selectedTextColor: Theme.ink
                    function save() { if (text.trim() !== "") Config.set("weather.city", text.trim()); box.editing = false; }
                    onAccepted: save()
                    Keys.onEscapePressed: box.editing = false
                }
            }
            Press { x: box.width - 158; width: 70; height: 38; visible: box.editing; text: "Save"; selected: true; onPressed: city.save() }
            Press { x: box.width - 84; width: 84; height: 38; visible: box.editing; text: "Cancel"; onPressed: box.editing = false }
        }
    }
}
