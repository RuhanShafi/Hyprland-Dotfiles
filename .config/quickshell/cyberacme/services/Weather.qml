pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// The forecast from wttr.in. `data` keeps the whole answer for the weather popout.
Singleton {
    id: root
    property var data: null
    property double updated: 0
    property double now: Date.now()
    property int failures: 0
    readonly property string city: Config.weather.city
    readonly property bool fresh: data !== null && now - updated < 3 * 3600 * 1000
    readonly property int degrees: fresh ? parseInt(data.current_condition[0].temp_C) : 0
    readonly property int feels: fresh ? parseInt(data.current_condition[0].FeelsLikeC) : 0
    // When rain is most likely in the next twelve hours: { chance, hours: from now, at: "16:00" }.
    readonly property var wet: {
        if (!fresh) return null;
        const at = new Date(now), hour = at.getHours() + at.getMinutes() / 60;
        const slots = [].concat(...data.weather.slice(0, 2).map((day, i) => (day.hourly ?? []).map(h => ({ chance: Math.max(+h.chanceofrain || 0, +h.chanceofsnow || 0), hours: parseInt(h.time) / 100 + 24 * i - hour, at: String(parseInt(h.time) / 100).padStart(2, "0") + ":00" }))));
        const near = slots.filter(s => s.hours > -3 && s.hours <= 12), top = Math.max(...near.map(s => s.chance));
        return near.find(s => s.chance === top) ?? null;
    }
    readonly property string words: fresh ? data.current_condition[0].weatherDesc[0].value.trim() : ""
    readonly property string icon: fresh ? iconFor(parseInt(data.current_condition[0].weatherCode), night) : "cloud"
    readonly property bool night: {
        if (!fresh) return false;
        const sky = data.weather[0].astronomy[0], at = new Date(now), minutes = at.getHours() * 60 + at.getMinutes();
        return minutes < clock(sky.sunrise) || minutes >= clock(sky.sunset);
    }

    function clock(text) {
        const [, h, m, half] = text.match(/(\d+):(\d+) (AM|PM)/) ?? [0, 6, 0, "AM"];
        return (h % 12 + (half === "PM" ? 12 : 0)) * 60 + +m;
    }
    function iconFor(code, dark) {
        if (code === 113) return dark ? "clear-night" : "sun";
        if ([116, 119, 122].includes(code)) return "cloud";
        if ([143, 248, 260].includes(code)) return "fog";
        if ([200, 386, 389, 392, 395].includes(code)) return "storm";
        if ([179, 182, 185, 227, 230, 281, 284, 311, 314, 317, 320, 323, 326, 329, 332, 335, 338, 350, 362, 365, 368, 371, 374, 377].includes(code)) return "snow";
        return "rain";
    }

    function refresh() { if (!fetch.running) fetch.running = true; }
    onCityChanged: { data = null; updated = 0; failures = 0; fetch.running = false; Qt.callLater(refresh); }

    Process {
        id: fetch
        running: true
        command: ["curl", "-fsS", "-m", "20", "https://wttr.in/" + encodeURIComponent(root.city) + "?format=j1"]
        stdout: StdioCollector { id: answer }
        onExited: code => {
            try {
                if (code !== 0) throw new Error("no answer");
                const parsed = JSON.parse(answer.text), data = parsed.data ?? parsed;
                if (isNaN(parseInt(data.current_condition[0].temp_C)) || !data.weather[0].astronomy[0].sunset) throw new Error("incomplete");
                root.data = data; root.updated = root.now = Date.now(); root.failures = 0;
            } catch (error) { root.failures++; }
        }
    }
    // Checks every minute, so it also catches up after sleep. Failures are retried after 1, 2, 4... up to 30 minutes.
    Timer {
        interval: 60000; running: true; repeat: true
        property double tried: Date.now()
        onTriggered: {
            root.now = Date.now();
            const wait = root.failures > 0 ? Math.min(30, Math.pow(2, root.failures - 1)) : Config.weather.minutes;
            if (root.now - (root.failures > 0 ? tried : root.updated) >= wait * 60000 - 5000) { tried = root.now; root.refresh(); }
        }
    }
}
