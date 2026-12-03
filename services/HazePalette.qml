pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.settings

// Wallpaper -> colour palette.
//   engine "matugen": runs `matugen image <wallpaper> --json hex` and reads Material You roles.
//   engine "native" : ImageMagick quantises the wallpaper to 8 colours, we pick the most
//                     vivid one and derive the roles with HSL maths (no extra tool beyond `magick`).
//   colorSource "manual": derives the roles from SettingsManager.appearance.accent.
// If anything fails the previous palette is kept, so the UI never flashes.
// Every role animates (see Behavior blocks) so a wallpaper change cross-fades the whole shell.
Singleton {
    id: root

    readonly property var pA: SettingsManager.appearance
    readonly property string wallpaper: SettingsManager.general.wallpaper

    // ---- the roles (Material 3 naming) ----
    property color surface:            "#07181d"
    property color surfaceContainer:   "#0d2429"
    property color surfaceHigh:        "#143037"
    property color fgSurface:          "#e2f3f0"
    property color fgSurfaceVariant:   "#9fbfbb"
    property color primary:            "#4fc3b8"
    property color fgPrimary:          "#00201d"
    property color primaryContainer:   "#124f4a"
    property color fgPrimaryContainer: "#b6f1ea"
    property color secondary:          "#6fb7e6"
    property color tertiary:           "#8fd98a"
    property color outline:            "#3d6762"
    property color error:              "#f07b8b"

    property string status: "default palette"

    readonly property int _ms: 450
    Behavior on surface            { ColorAnimation { duration: root._ms } }
    Behavior on surfaceContainer   { ColorAnimation { duration: root._ms } }
    Behavior on surfaceHigh        { ColorAnimation { duration: root._ms } }
    Behavior on fgSurface          { ColorAnimation { duration: root._ms } }
    Behavior on fgSurfaceVariant   { ColorAnimation { duration: root._ms } }
    Behavior on primary            { ColorAnimation { duration: root._ms } }
    Behavior on fgPrimary          { ColorAnimation { duration: root._ms } }
    Behavior on primaryContainer   { ColorAnimation { duration: root._ms } }
    Behavior on fgPrimaryContainer { enabled: !Dbg.has("palette"); ColorAnimation { duration: root._ms } }
    Behavior on secondary          { ColorAnimation { duration: root._ms } }
    Behavior on tertiary           { ColorAnimation { duration: root._ms } }
    Behavior on outline            { ColorAnimation { duration: root._ms } }

    // ---------------------------------------------------------------
    // Triggers: anything that should recompute the palette (debounced)
    // ---------------------------------------------------------------
    Timer { id: debounce; interval: 250; onTriggered: root.regenerate() }
    function schedule() { debounce.restart() }

    Connections {
        target: SettingsManager
        function onReadyChanged() { root.schedule() }
    }
    onWallpaperChanged: schedule()
    Connections {
        target: root.pA
        function onColorSourceChanged() { root.schedule() }
        function onPaletteEngineChanged() { root.schedule() }
        function onMatugenSchemeChanged() { root.schedule() }
        function onDarkChanged() { root.schedule() }
        function onAccentSeedChanged() { root.schedule() }
    }

    function regenerate() {
        if (!SettingsManager.ready) return
        if (pA.colorSource === "manual" || wallpaper === "") {
            deriveFromHex(pA.accentSeed)
            status = "manual accent"
        } else if (pA.paletteEngine === "matugen") {
            matugen.running = false
            matugen.running = true
        } else {
            native.running = false
            native.running = true
        }
    }

    // ---------------------------------------------------------------
    // Engine 1: matugen
    // ---------------------------------------------------------------
    Process {
        id: matugen
        command: ["matugen", "image", root.wallpaper,
                  "--json", "hex", "--dry-run",
                  "-t", root.pA.matugenScheme,
                  "-m", root.pA.dark ? "dark" : "light"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.applyMatugen(JSON.parse(text)) }
                catch (e) {
                    root.status = "matugen output not understood, using native engine"
                    native.running = true
                }
            }
        }
        // matugen missing / failed -> fall back to the native engine
        onExited: (code) => { if (code !== 0) { root.status = "matugen failed, using native engine"; native.running = true } }
    }

    // matugen's JSON layout differs between releases:
    //   {colors:{dark:{primary:"#.."}}}   or   {colors:{primary:{dark:"#.."}}}  (value may be {color:"#.."})
    function applyMatugen(json) {
        const c = json.colors
        const mode = pA.dark ? "dark" : "light"
        function pick(key, fallback) {
            let v = c[mode] && c[mode][key]
            if (v === undefined && c[key]) v = c[key][mode]
            if (v && typeof v === "object") v = v.color || v.hex || v.default
            return v ? v : fallback
        }
        surface            = pick("surface", surface)
        surfaceContainer   = pick("surface_container", surfaceContainer)
        surfaceHigh        = pick("surface_container_high", surfaceHigh)
        fgSurface          = pick("on_surface", fgSurface)
        fgSurfaceVariant   = pick("on_surface_variant", fgSurfaceVariant)
        primary            = pick("primary", primary)
        fgPrimary          = pick("on_primary", fgPrimary)
        primaryContainer   = pick("primary_container", primaryContainer)
        fgPrimaryContainer = pick("on_primary_container", fgPrimaryContainer)
        secondary          = pick("secondary", secondary)
        tertiary           = pick("tertiary", tertiary)
        outline            = pick("outline", outline)
        error              = pick("error", error)
        status = "matugen · " + pA.matugenScheme
    }

    // ---------------------------------------------------------------
    // Engine 2: native (ImageMagick quantise + HSL maths)
    // ---------------------------------------------------------------
    Process {
        id: native
        command: ["magick", root.wallpaper, "-resize", "96x96!", "-colors", "8", "-unique-colors", "txt:-"]
        stdout: StdioCollector {
            onStreamFinished: {
                const hexes = text.match(/#[0-9A-Fa-f]{6}/g) || []
                let best = null, bestScore = -1
                for (const h of hexes) {
                    const col = Qt.color(h)
                    // vivid, not too dark / light
                    const score = col.hslSaturation * (1 - Math.abs(col.hslLightness - 0.5) * 1.4)
                    if (score > bestScore) { bestScore = score; best = h }
                }
                if (best) { root.deriveFromHex(best); root.status = "native · " + best }
            }
        }
    }

    // Build every role from one seed colour.
    function deriveFromHex(hex) {
        const seed = Qt.color(hex)
        const h = seed.hslHue < 0 ? 0 : seed.hslHue
        const s = Math.max(0.35, Math.min(0.85, seed.hslSaturation))
        const wrap = v => ((v % 1) + 1) % 1
        if (pA.dark) {
            surface            = Qt.hsla(h, s * 0.35, 0.075, 1)
            surfaceContainer   = Qt.hsla(h, s * 0.32, 0.115, 1)
            surfaceHigh        = Qt.hsla(h, s * 0.30, 0.16, 1)
            fgSurface          = Qt.hsla(h, 0.18, 0.92, 1)
            fgSurfaceVariant   = Qt.hsla(h, 0.12, 0.72, 1)
            primary            = Qt.hsla(h, s, 0.72, 1)
            fgPrimary          = Qt.hsla(h, s * 0.6, 0.16, 1)
            primaryContainer   = Qt.hsla(h, s * 0.6, 0.30, 1)
            fgPrimaryContainer = Qt.hsla(h, 0.8, 0.90, 1)
            secondary          = Qt.hsla(wrap(h + 0.06), s * 0.7, 0.76, 1)
            tertiary           = Qt.hsla(wrap(h + 0.18), s * 0.8, 0.78, 1)
            outline            = Qt.hsla(h, 0.15, 0.40, 1)
        } else {
            surface            = Qt.hsla(h, s * 0.35, 0.97, 1)
            surfaceContainer   = Qt.hsla(h, s * 0.30, 0.93, 1)
            surfaceHigh        = Qt.hsla(h, s * 0.28, 0.89, 1)
            fgSurface          = Qt.hsla(h, 0.30, 0.11, 1)
            fgSurfaceVariant   = Qt.hsla(h, 0.15, 0.32, 1)
            primary            = Qt.hsla(h, s, 0.42, 1)
            fgPrimary          = Qt.hsla(h, 0.2, 0.98, 1)
            primaryContainer   = Qt.hsla(h, s * 0.8, 0.86, 1)
            fgPrimaryContainer = Qt.hsla(h, 0.8, 0.14, 1)
            secondary          = Qt.hsla(wrap(h + 0.06), s * 0.6, 0.40, 1)
            tertiary           = Qt.hsla(wrap(h + 0.18), s * 0.7, 0.40, 1)
            outline            = Qt.hsla(h, 0.12, 0.60, 1)
        }
    }

    Component.onCompleted: schedule()
}
