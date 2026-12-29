pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "../config"

Singleton {
    id: weather

    property bool loading: false
    property bool ready: false
    property string errorText: ""

    property string locationName: "Detecting..."
    property real temperature: 0
    property real feelsLike: 0
    property int humidity: 0
    property real windSpeed: 0
    property int weatherCode: 0
    property bool isDay: true
    property string conditionText: "—"
    property string conditionIcon: "☀"
    property string lastUpdated: ""

    // Arrays of objects for Weather tab
    property var hourly: []
    property var daily: []

    property bool _pendingRefresh: false

    readonly property string unitSymbol: Config.dashboard.weatherUnit === "F" ? "°F" : "°C"

    function formatTemp(val: real): string {
        return `${Math.round(val)}${unitSymbol}`;
    }

    function describeWmo(code: int, day: bool): var {
        if (code === 0)
            return { text: day ? "Clear Sky" : "Clear Night", icon: day ? "☀" : "☾" };
        if (code === 1 || code === 2)
            return { text: "Partly Cloudy", icon: day ? "⛅" : "☁" };
        if (code === 3)
            return { text: "Overcast", icon: "☁" };
        if (code === 45 || code === 48)
            return { text: "Foggy", icon: "≋" };
        if (code >= 51 && code <= 57)
            return { text: "Drizzle", icon: "☂" };
        if ((code >= 61 && code <= 67) || (code >= 80 && code <= 82))
            return { text: "Rain", icon: "☂" };
        if ((code >= 71 && code <= 77) || (code >= 85 && code <= 86))
            return { text: "Snow", icon: "❄" };
        if (code >= 95)
            return { text: "Thunderstorm", icon: "⚡" };
        return { text: "Fair", icon: day ? "☀" : "☾" };
    }

    function dayShortName(isoDate: string, idx: int): string {
        if (idx === 0)
            return "Today";
        const parts = isoDate.split("-");
        if (parts.length !== 3)
            return isoDate;
        const d = new Date(Number(parts[0]), Number(parts[1]) - 1, Number(parts[2]));
        const names = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"];
        return names[d.getDay()] || isoDate;
    }

    function parseResult(raw: string): void {
        loading = false;
        try {
            const payload = JSON.parse(raw);
            if (!payload || payload.error) {
                errorText = payload && payload.error ? String(payload.error) : "Weather unavailable";
                return;
            }
            const cur = payload.weather && payload.weather.current;
            if (!cur) {
                errorText = "No forecast data";
                return;
            }

            errorText = "";
            locationName = payload.city || "Local";
            temperature = Number(cur.temperature_2m) || 0;
            feelsLike = Number(cur.apparent_temperature) || temperature;
            humidity = Math.round(Number(cur.relative_humidity_2m) || 0);
            windSpeed = Number(cur.wind_speed_10m) || 0;
            weatherCode = Math.round(Number(cur.weather_code) || 0);
            isDay = (cur.is_day === undefined) ? true : (Number(cur.is_day) === 1);

            const desc = describeWmo(weatherCode, isDay);
            conditionText = desc.text;
            conditionIcon = desc.icon;

            // Parse next 6 hours from current hour (respecting per-hour is_day)
            const hData = payload.weather.hourly;
            let nextHours = [];
            if (hData && hData.time && hData.temperature_2m) {
                const nowIso = cur.time || "";
                let startIdx = 0;
                for (let i = 0; i < hData.time.length; i++) {
                    if (hData.time[i] >= nowIso) {
                        startIdx = i;
                        break;
                    }
                }
                for (let j = startIdx; j < Math.min(hData.time.length, startIdx + 6); j++) {
                    const tStr = String(hData.time[j]);
                    const hh = tStr.length >= 16 ? tStr.substring(11, 16) : tStr;
                    const hCode = Math.round(Number(hData.weather_code[j]) || 0);
                    const hIsDay = (hData.is_day && hData.is_day[j] !== undefined)
                        ? (Number(hData.is_day[j]) === 1)
                        : isDay;
                    const hInfo = describeWmo(hCode, hIsDay);
                    nextHours.push({
                        time: hh,
                        temp: Number(hData.temperature_2m[j]) || 0,
                        rain: Math.round(Number(hData.precipitation_probability ? hData.precipitation_probability[j] : 0) || 0),
                        icon: hInfo.icon
                    });
                }
            }
            hourly = nextHours;

            // Parse 5-day forecast with overall range for proportional range bars
            const dData = payload.weather.daily;
            let nextDays = [];
            if (dData && dData.time) {
                const count = Math.min(5, dData.time.length);
                let minTemp = Infinity;
                let maxTemp = -Infinity;
                for (let k = 0; k < count; k++) {
                    const lo = Number(dData.temperature_2m_min[k]) || 0;
                    const hi = Number(dData.temperature_2m_max[k]) || 0;
                    if (lo < minTemp) minTemp = lo;
                    if (hi > maxTemp) maxTemp = hi;
                }
                const span = Math.max(1, maxTemp - minTemp);

                for (let k = 0; k < count; k++) {
                    const dCode = Math.round(Number(dData.weather_code[k]) || 0);
                    const dInfo = describeWmo(dCode, true);
                    const lo = Number(dData.temperature_2m_min[k]) || 0;
                    const hi = Number(dData.temperature_2m_max[k]) || 0;
                    const startFrac = Math.max(0, Math.min(0.92, (lo - minTemp) / span));
                    const endFrac = Math.max(startFrac + 0.08, Math.min(1.0, (hi - minTemp) / span));
                    nextDays.push({
                        day: dayShortName(String(dData.time[k]), k),
                        icon: dInfo.icon,
                        text: dInfo.text,
                        low: lo,
                        high: hi,
                        barStart: startFrac,
                        barWidth: Math.max(0.08, endFrac - startFrac),
                        rain: Math.round(Number(dData.precipitation_probability_max ? dData.precipitation_probability_max[k] : 0) || 0)
                    });
                }
            }
            daily = nextDays;

            lastUpdated = Qt.formatTime(new Date(), "HH:mm");
            ready = true;
        } catch (e) {
            errorText = "Offline or parse error";
            console.warn("[WeatherService] Parse failed:", e);
        }
    }

    function refresh(): void {
        if (fetchProc.running) {
            _pendingRefresh = true;
            return;
        }
        _pendingRefresh = false;
        loading = true;
        const unitParam = Config.dashboard.weatherUnit === "F" ? "fahrenheit" : "celsius";
        const loc = (Config.dashboard.weatherLocation || "").trim();

        const pyScript = `
import json, sys, urllib.request, urllib.parse
loc = sys.argv[1].strip()
unit = sys.argv[2].strip()
try:
    lat = lon = None
    city = ""
    if loc:
        q = urllib.parse.quote(loc)
        with urllib.request.urlopen(f"https://geocoding-api.open-meteo.com/v1/search?name={q}&count=1&format=json", timeout=6) as r:
            g = json.loads(r.read().decode())
        res = (g.get("results") or [None])[0]
        if not res:
            print(json.dumps({"error": f"City not found: {loc}"}))
            sys.exit(0)
        lat, lon = res["latitude"], res["longitude"]
        city = res.get("name", loc)
        if res.get("country_code"):
            city = f"{city}, {res['country_code']}"
    else:
        with urllib.request.urlopen("https://ipwho.is/", timeout=6) as r:
            ip = json.loads(r.read().decode())
        lat, lon = ip.get("latitude"), ip.get("longitude")
        city = ip.get("city") or ip.get("region") or "Local"
        if ip.get("country_code"):
            city = f"{city}, {ip['country_code']}"
    if lat is None or lon is None:
        print(json.dumps({"error": "Location unavailable"}))
        sys.exit(0)
    url = (
        f"https://api.open-meteo.com/v1/forecast?latitude={lat}&longitude={lon}"
        f"&current=temperature_2m,relative_humidity_2m,apparent_temperature,is_day,weather_code,wind_speed_10m"
        f"&hourly=temperature_2m,weather_code,precipitation_probability,is_day&forecast_hours=12"
        f"&daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max&forecast_days=5"
        f"&temperature_unit={unit}&timezone=auto"
    )
    with urllib.request.urlopen(url, timeout=8) as r:
        w = json.loads(r.read().decode())
    print(json.dumps({"city": city, "weather": w}))
except Exception as e:
    print(json.dumps({"error": str(e)}))
`;
        fetchProc.command = ["python3", "-c", pyScript, loc, unitParam];
        fetchProc.running = true;
    }

    Process {
        id: fetchProc
        stdout: StdioCollector {
            onStreamFinished: weather.parseResult(this.text)
        }
        onExited: {
            if (weather._pendingRefresh) {
                weather._pendingRefresh = false;
                weather.refresh();
            }
        }
    }

    Timer {
        interval: 20 * 60 * 1000
        repeat: true
        running: true
        onTriggered: weather.refresh()
    }

    Connections {
        target: Config.dashboard
        function onWeatherLocationChanged(): void {
            refetchDebounce.restart();
        }
        function onWeatherUnitChanged(): void {
            weather.refresh();
        }
    }

    Timer {
        id: refetchDebounce
        interval: 600
        repeat: false
        onTriggered: weather.refresh()
    }

    Component.onCompleted: refresh()
}
