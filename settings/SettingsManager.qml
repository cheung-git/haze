pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Central, persistent, live-reloading settings store.
//   ~/.config/haze/settings.json   <-> QML properties
//
// Every value below is bound to the JSON file through JsonAdapter:
//   * change a property anywhere (the Settings app does this) -> file is written
//   * edit the file by hand / sync it with dotfiles -> UI updates live
// Missing keys fall back to the defaults declared here, so adding a new setting
// never needs a migration.
Singleton {
    id: root

    // ---- public groups (SettingsManager.appearance.barOpacity, ...) ----
    readonly property alias general:    adapter.general
    readonly property alias appearance: adapter.appearance
    readonly property alias anim:       adapter.anim
    readonly property alias bar:        adapter.bar
    readonly property alias desktop:    adapter.desktop
    readonly property alias cava:       adapter.cava
    readonly property alias weather:    adapter.weather
    readonly property alias lock:       adapter.lock
    readonly property alias launcher:   adapter.launcher
    readonly property alias corners:    adapter.corners
    readonly property alias notify:     adapter.notify
    readonly property alias keys:       adapter.keys
    readonly property alias power:      adapter.power
    readonly property alias terminal:   adapter.terminal

    readonly property string home: Quickshell.env("HOME")
    readonly property string dir:  home + "/.config/haze"
    readonly property string file: dir + "/settings.json"
    property bool ready: false

    // Compositor: "auto" resolves from the environment.
    readonly property string compositor: {
        if (general.compositor !== "auto") return general.compositor
        if (Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE")) return "hyprland"
        if (Quickshell.env("SWAYSOCK")) return "sway"
        return "generic"
    }

    // Reset one group back to its defaults (used by "Reset" buttons).
    function reset(group) {
        const fresh = defaults[group]
        if (!fresh) return
        const target = root[group]
        for (const k in fresh) target[k] = fresh[k]
    }

    // Convenience for the Settings app: set a nested value by dotted path.
    function set(path, value) {
        const parts = path.split(".")
        let o = root
        for (let i = 0; i < parts.length - 1; i++) o = o[parts[i]]
        o[parts[parts.length - 1]] = value
    }

    // Widget placement helper: desktop.widgets is a plain JSON object.
    // "Super + Shift + L" -> { m: "SUPER SHIFT", k: "L" }
    function parseCombo(x) {
        const mods = { super: "SUPER", win: "SUPER", mod: "SUPER", meta: "SUPER", ctrl: "CTRL", control: "CTRL", alt: "ALT", shift: "SHIFT" }
        const named = { space: "SPACE", enter: "RETURN", return: "RETURN", tab: "TAB", esc: "ESCAPE", escape: "ESCAPE",
                        ",": "comma", ".": "period", "-": "minus", "=": "equal", "/": "slash", ";": "semicolon" }
        const set = []
        let key = ""
        const parts = String(x || "").split(/\s*\+\s*|\s+/).filter(t => t !== "")
        for (let i = 0; i < parts.length; i++) {
            const t = parts[i], l = t.toLowerCase()
            if (mods[l]) { if (set.indexOf(mods[l]) < 0) set.push(mods[l]) }
            else key = named[l] ? named[l] : (t.length === 1 ? t.toUpperCase() : t)
        }
        const order = ["SUPER", "CTRL", "ALT", "SHIFT"]
        return { m: order.filter(o => set.indexOf(o) >= 0).join(" "), k: key }
    }
    // old entries stored m/k separately
    function comboOf(b) {
        if (!b) return ""
        if (b.x !== undefined) return b.x
        const mm = (b.m || "").split(" ").filter(t => t !== "").map(t => t.charAt(0) + t.slice(1).toLowerCase())
        return mm.concat(b.k ? [b.k] : []).join(" + ")
    }
    // shortcuts as "MODS|KEY|COMMAND" lines for scripts/hypr-integrate.sh ("-" = none)
    function bindsText() {
        const l = keys.list || []
        const out = []
        for (let i = 0; i < l.length; i++) {
            const b = l[i]
            if (!b) continue
            const p = parseCombo(comboOf(b))
            if (p.k === "") continue
            const c = b.a === "cmd" ? (b.c || "") : "qs -c haze ipc call haze " + b.a
            if (c === "") continue
            out.push(p.m + "|" + p.k + "|" + c)
        }
        return out.length ? out.join("\n") : "-"
    }

    function widgetCfg(id) {
        const w = desktop.widgets[id]
        return w ? w : { enabled: false, x: 0.5, y: 0.5 }
    }
    // desktop gadgets (clocks, timers...): instances live in desktop.widgets with a "type" field
    readonly property var widgetIds: Object.keys(desktop.widgets || {}).filter(k => desktop.widgets[k] && desktop.widgets[k].type)
    readonly property var desktopIds: widgetIds.filter(k => !desktop.widgets[k].lockOnly && !desktop.widgets[k].tray)   // drawn on the desktop itself
    readonly property var manageIds: widgetIds.filter(k => !desktop.widgets[k].lockOnly)                          // desktop + tray contents
    readonly property var trayIds: widgetIds.filter(k => desktop.widgets[k].type === "tray")
    function trayMembers(tid) { return widgetIds.filter(k => desktop.widgets[k].tray === tid) }
    function moveToTray(id, tid) { if (id !== tid && widgetCfg(id).type !== "tray") setWidgetCfg(id, { tray: tid }) }
    function takeOut(id) {
        const t = widgetCfg(widgetCfg(id).tray)
        setWidgetCfg(id, { tray: "", x: Math.min(0.9, (t.x || 0.5) + 0.02), y: Math.min(0.9, (t.y || 0.5) + 0.16) })
    }
    // a widget that lives on the lock screen only (never drawn on the desktop)
    function addLockWidget(type) {
        const id = "w" + Date.now().toString(36)
        const n = widgetIds.filter(k => desktop.widgets[k].lockOnly).length
        setWidgetCfg(id, { type: type, enabled: true, s: 1, lockOnly: true, lock: true, x: 0.5, y: 0.5, lx: 0.16 + (n % 5) * 0.17, ly: 0.80 - Math.floor(n / 5) * 0.2 })
        return id
    }
    function addWidget(type) {
        const id = "w" + Date.now().toString(36)
        const n = widgetIds.length
        setWidgetCfg(id, { type: type, enabled: true, s: 1, x: 0.42 + (n % 4) * 0.05, y: 0.35 + (n % 3) * 0.08 })
        return id
    }
    function removeWidget(id) {
        const all = Object.assign({}, desktop.widgets)
        for (const k of Object.keys(all)) if (all[k] && all[k].tray === id) all[k] = Object.assign({}, all[k], { tray: "" })   // contents go back to the desktop
        delete all[id]
        desktop.widgets = all
    }
    function setWidgetCfg(id, patch) {
        const all = Object.assign({}, desktop.widgets)
        all[id] = Object.assign({}, widgetCfg(id), patch)
        desktop.widgets = all      // reassign so JsonAdapter notices
    }

    // Bump launch counts for the "Most used" grid.
    function bumpUsage(appId) {
        const u = Object.assign({}, launcher.usage)
        u[appId] = (u[appId] || 0) + 1
        launcher.usage = u
    }

    readonly property var defaults: ({
        appearance: {
            barOpacity: 0.72, widgetOpacity: 0.55, popupOpacity: 0.88, lockOpacity: 0.45,
            blurMode: "shell", blurStrength: 0.8,
            dimMode: "whole", dim: 0.35,
            borderPx: 0, borderColor: "", borderAlpha: 0.10,
            radius: 1.0,
            fontFamily: "Inter", monoFamily: "JetBrains Mono", fontSize: 13,
            iconFont: "Symbols Nerd Font",
            colorSource: "wallpaper", paletteEngine: "matugen", matugenScheme: "scheme-content",
            dark: true, accentSeed: "#4fc3b8"
        },
        anim: { enabled: true, duration: 340, easing: "Liquid", hoverScale: 1.03 },
        bar: {
            mode: "island", height: 38, margin: 8, spacing: 8, autoHide: false, tray: true,
            left: ["launcher", "workspaces", "media"],
            center: ["clock"],
            right: ["weather", "cava", "status"]
        }
    })

    FileView {
        id: fv
        path: root.ready ? root.file : ""
        watchChanges: false
        printErrors: false
        onAdapterUpdated: writeAdapter()
        onLoaded: {
            if (adapter.desktop.layoutRev < 6) {
                const old = adapter.desktop.widgets || ({})
                const all = {}
                for (const k in old) if (old[k] && old[k].type) all[k] = old[k]      // keep gadgets you added
                if (!Object.keys(all).some(k => all[k].type === "greeting")) all.wgreeting = { type: "greeting", enabled: true, x: 0.10, y: 0.165 }
                if (!Object.keys(all).some(k => all[k].type === "system"))   all.wsystem = { type: "system", style: "lines", enabled: true, x: 0.925, y: 0.175 }
                if (!Object.keys(all).some(k => all[k].type === "visualizer")) all.wvisualizer = { type: "visualizer", enabled: true, x: 0.50, y: 0.95, pill: false, full: true }
                // rev 6: new default spots (only for widgets still at their old default position)
                for (const k in all) {
                    const w = all[k]
                    if (w.type === "greeting" && w.x === 0.10 && w.y === 0.20) { w.y = 0.165 }
                    if (w.type === "system" && w.x === 0.925 && w.y === 0.22) { w.y = 0.175 }
                    if (w.type === "visualizer") { all[k] = Object.assign({}, w, { x: 0.50, y: 0.95, full: true, pill: false }) }
                }
                adapter.desktop.widgets = all
                adapter.desktop.layoutRev = 6
            }
        }
        // First run: create the file from the defaults declared below.
        onLoadFailed: error => { if (error === FileViewError.FileNotFound) writeAdapter() }

        adapter: JsonAdapter {
            id: adapter

            property JsonObject general: JsonObject {
                property string userName: ""            // "" = $USER
                property string tagline: ""              // custom override; empty = by time of day
                property bool   autoTagline: true
                property bool   use24h: false
                property string wallpaper: ""           // absolute path
                property bool   randomStart: true       // random wallpaper each login
                property bool   rotateEnabled: false    // change wallpaper automatically
                property int    rotateMinutes: 30
                property bool   rotateShuffle: true
                property string wallpaperDir: ""        // optional folder for the picker
                property string compositor: "auto"      // auto | hyprland | sway | generic
                property string avatar: ""              // "" = ~/.face
            }

            property JsonObject appearance: JsonObject {
                property real   barOpacity: 0.72
                property real   widgetOpacity: 0.55
                property real   popupOpacity: 0.88
                property real   lockOpacity: 0.45
                property string blurMode: "shell"       // off | shell | compositor
                property real   blurStrength: 0.8       // 0..1
                property string dimMode: "whole"        // off | whole | behind
                property real   dim: 0.35               // 0..1
                property int    borderPx: 0
                property string borderColor: ""         // "" = follow palette
                property real   borderAlpha: 0.10
                property real   radius: 1.0             // 0 = sharp ... 1 = full pill
                property string fontFamily: "Inter"
                property string monoFamily: "JetBrains Mono"
                property int    fontSize: 13
                property string iconFont: "Symbols Nerd Font"
                property string colorSource: "wallpaper" // wallpaper | manual
                property string paletteEngine: "matugen" // matugen | native
                property string matugenScheme: "scheme-content"
                property bool   dark: true
                property string accentSeed: "#4fc3b8"   // used when colorSource = manual
            }

            property JsonObject anim: JsonObject {
                property bool   enabled: true
                property int    duration: 340
                property string easing: "Liquid"        // key of Theme.easings
                property real   hoverScale: 1.03
            }

            property JsonObject bar: JsonObject {
                property string mode: "island"          // island | notch | attached | off
                property int    height: 38
                property int    margin: 8
                property int    spacing: 8
                property bool   autoHide: false
                property bool   tray: true              // show app tray icons (e.g. NordVPN)
                property string position: "top"        // custom mode: top | bottom
                property real   widthPct: 0.7           // custom mode: 0.3 .. 1
                // modules: launcher workspaces media clock weather cava status
                property var left:   ["launcher", "workspaces", "media"]
                property var center: ["clock"]
                property var right:  ["weather", "cava", "status"]
            }

            property JsonObject desktop: JsonObject {
                property bool   showWallpaper: true
                property int    layoutRev: 0            // bumps when default widget positions change
                property bool   gamingMode: false       // pause the desktop layer and Cava (manual)
                property bool   pauseInFullscreen: true // ...automatically while a fullscreen app is focused
                // per-widget placement, fractions of the screen (0..1) of the widget's centre
                property var widgets: ({
                    wgreeting:   { type: "greeting",   enabled: true, x: 0.10, y: 0.165 },
                    wsystem:     { type: "system",     style: "lines", enabled: true, x: 0.925, y: 0.175 },
                    wvisualizer: { type: "visualizer", enabled: true, x: 0.50, y: 0.95, pill: false, full: true }
                })
            }

            property JsonObject cava: JsonObject {
                property bool   enabled: true
                property string location: "desktop"     // bar | desktop
                property int    bars: 20
                property int    sensitivity: 100        // cava autosens on; this is the base gain
                property int    smoothing: 77           // cava noise_reduction 0..100
                property int    framerate: 60
                property string style: "bars"           // bars | mirror | dots
                property real   barSpacing: 0.35        // fraction of bar width
                property string gradientFrom: ""        // "" = palette primary
                property string gradientTo: ""          // "" = palette tertiary
                property string source: "auto"          // cava input.source
            }

            property JsonObject weather: JsonObject {
                property bool   enabled: true
                property string city: "London"
                property real   lat: 51.5072
                property real   lon: -0.1276
                property string units: "metric"         // metric | imperial
                property int    refreshMinutes: 20
            }

            property JsonObject lock: JsonObject {
                property bool   blur: true
                property real   blurStrength: 1.0
                property bool   showAvatar: true
                property bool   showWeather: false
                property string pamConfig: "login"
                property string bgMode: "desktop"       // desktop | random | pick
                property string bgPath: ""
                property bool   kenBurns: true
                property bool   ambient: true
                property string clockStyle: "big"       // big | analog | flip | minimal
                property bool   showGreeting: true
                property bool   showWidgets: true
            }

            property JsonObject terminal: JsonObject {
                property bool enabled: true              // colour terminals from the palette
                property bool hook: true                 // also colour new terminals (shell rc line)
                property bool promptEnabled: true        // coloured prompt (needs the shell hook)
                property string promptStyle: "userhost"  // user | userhost | full
                property string promptSymbol: "\u203a"  // the character before the cursor
                property string promptName: ""           // empty = your login name
            }
            property JsonObject power: JsonObject {
                property bool idleEnabled: false         // lock + suspend after being idle
                property int  idleMinutes: 15
            }
            property JsonObject keys: JsonObject {
                property var list: [
                    { x: "Super + Space",      a: "launcher", c: "" },
                    { x: "Super + C",          a: "calendar", c: "" },
                    { x: "Super + W",          a: "weather",  c: "" },
                    { x: "Super + comma",      a: "settings", c: "" },
                    { x: "Super + Shift + L",  a: "lock",     c: "" }
                ]
            }
            property JsonObject launcher: JsonObject {
                property int    columns: 6
                property int    rows: 2
                property var    usage: ({})
                property var    history: []
            }

            property JsonObject notify: JsonObject {
                property bool popups: true
                property bool dnd: false
                property int  seconds: 6
            }

            property JsonObject corners: JsonObject {
                property bool   enabled: true
                // none | launcher | calendar | weather | settings | lock | cava
                property string topLeft: "launcher"
                property string topRight: "calendar"
                property string bottomLeft: "none"
                property string bottomRight: "none"
                property int    delayMs: 1000           // hover this long before firing
            }
        }
    }

    // Make sure ~/.config/haze exists before FileView tries to write there.
    Process {
        running: true
        command: ["mkdir", "-p", root.dir]
        onExited: root.ready = true
    }
}
