pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.settings

// Open-Meteo (no API key). Uses `curl`, which is on every Fedora install.
//   current + 24 h hourly + 7 day daily  ->  properties below.
// City lookup: Weather.lookup("Paris") fills lat/lon/city in settings and refreshes.
Singleton {
    id: root

    readonly property var pC: SettingsManager.weather
    readonly property bool metric: pC.units === "metric"

    property bool loaded: false
    property real temp: 0
    property real feels: 0
    property int  code: 0
    property real humidity: 0       // %
    property real wind: 0           // m/s or mph
    property real rainChance: 0     // %
    property bool isDay: true
    property var  hourly: []        // [{ time: Date, temp, code, rain }]
    property var  daily: []         // [{ date: Date, min, max, code }]

    readonly property string icon: iconFor(code, isDay)
    readonly property string desc: describe(code)
    readonly property string unit: metric ? "°C" : "°F"

    function refresh() {
        if (!pC.enabled || !SettingsManager.ready) return
        const url = "https://api.open-meteo.com/v1/forecast"
            + "?latitude=" + pC.lat + "&longitude=" + pC.lon
            + "&current=temperature_2m,apparent_temperature,relative_humidity_2m,weather_code,wind_speed_10m,is_day,precipitation"
            + "&hourly=temperature_2m,weather_code,precipitation_probability"
            + "&daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max"
            + "&forecast_days=7&timezone=auto"
            + "&temperature_unit=" + (metric ? "celsius" : "fahrenheit")
            + "&wind_speed_unit=" + (metric ? "ms" : "mph")
        fetch.command = ["curl", "-fsS", "--max-time", "15", url]
        fetch.running = true
    }

    function lookup(name) {
        geo.command = ["curl", "-fsS", "--max-time", "15",
                       "https://geocoding-api.open-meteo.com/v1/search?count=1&name=" + encodeURIComponent(name)]
        geo.running = true
    }

    Process {
        id: fetch
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const j = JSON.parse(text)
                    const c = j.current
                    root.temp = c.temperature_2m
                    root.feels = c.apparent_temperature
                    root.humidity = c.relative_humidity_2m
                    root.code = c.weather_code
                    root.wind = c.wind_speed_10m
                    root.isDay = c.is_day === 1

                    // hourly: next 24 h starting from the current hour
                    const now = Date.now()
                    const hs = []
                    for (let i = 0; i < j.hourly.time.length && hs.length < 24; i++) {
                        const t = new Date(j.hourly.time[i])
                        if (t.getTime() < now - 3600 * 1000) continue
                        hs.push({ time: t, temp: j.hourly.temperature_2m[i],
                                  code: j.hourly.weather_code[i],
                                  rain: j.hourly.precipitation_probability[i] })
                    }
                    root.hourly = hs
                    root.rainChance = hs.length ? hs[0].rain : 0

                    const ds = []
                    for (let i = 0; i < j.daily.time.length; i++)
                        ds.push({ date: new Date(j.daily.time[i]), min: j.daily.temperature_2m_min[i],
                                  max: j.daily.temperature_2m_max[i], code: j.daily.weather_code[i] })
                    root.daily = ds
                    root.loaded = true
                } catch (e) { console.warn("Haze weather: bad response", e) }
            }
        }
    }

    Process {
        id: geo
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const r = JSON.parse(text).results[0]
                    SettingsManager.weather.city = r.name
                    SettingsManager.weather.lat = r.latitude
                    SettingsManager.weather.lon = r.longitude
                    root.refresh()
                } catch (e) { console.warn("Haze weather: city not found") }
            }
        }
    }

    Timer {
        interval: Math.max(5, Number(root.pC.refreshMinutes) || 20) * 60 * 1000
        repeat: true; running: root.pC.enabled
        triggeredOnStart: false
        onTriggered: root.refresh()
    }
    Connections {
        target: SettingsManager
        function onReadyChanged() { root.refresh() }
    }
    Connections {
        target: root.pC
        function onUnitsChanged() { root.refresh() }
        function onEnabledChanged() { root.refresh() }
    }

    // WMO weather codes -> Nerd Font "Weather Icons" glyphs
    function iconFor(code, day) {
        if (code === 0)  return day ? "\ue30d" : "\ue32b"          // clear
        if (code <= 2)   return day ? "\ue302" : "\ue37e"          // partly cloudy
        if (code === 3)  return "\ue312"                           // overcast
        if (code <= 48)  return "\ue313"                           // fog
        if (code <= 57)  return "\ue31c"                           // drizzle
        if (code <= 67)  return "\ue318"                           // rain
        if (code <= 77)  return "\ue31a"                           // snow
        if (code <= 82)  return "\ue319"                           // showers
        if (code <= 86)  return "\ue31a"                           // snow showers
        return "\ue31d"                                            // thunderstorm
    }
    function describe(code) {
        if (code === 0) return "Clear"
        if (code <= 2) return "Partly cloudy"
        if (code === 3) return "Overcast"
        if (code <= 48) return "Fog"
        if (code <= 57) return "Drizzle"
        if (code <= 67) return "Rain"
        if (code <= 77) return "Snow"
        if (code <= 82) return "Showers"
        if (code <= 86) return "Snow showers"
        return "Thunderstorm"
    }
}
