pragma Singleton
import QtQuick
import Quickshell
import qs.settings

// Semantic design tokens. UI code only ever talks to Theme, never to raw settings/palette,
// so a settings change or wallpaper change restyles everything through bindings.
Singleton {
    id: root

    readonly property var pA: SettingsManager.appearance
    readonly property var pM: SettingsManager.anim

    // ---------- colours ----------
    readonly property color accent:        HazePalette.primary
    readonly property color accentText:    HazePalette.fgPrimary
    readonly property color accentSoft:    HazePalette.primaryContainer
    readonly property color accentSoftText: HazePalette.fgPrimaryContainer
    readonly property color accent2:       HazePalette.secondary
    readonly property color accent3:       HazePalette.tertiary
    readonly property color text:          HazePalette.fgSurface
    readonly property color textDim:       HazePalette.fgSurfaceVariant
    readonly property color surface:       HazePalette.surface
    readonly property color surfaceHi:     HazePalette.surfaceContainer
    readonly property color surfaceTop:    HazePalette.surfaceHigh
    readonly property color danger:        HazePalette.error
    readonly property color border: {
        const c = pA.borderColor !== "" ? Qt.color(pA.borderColor) : HazePalette.primary
        return Qt.rgba(c.r, c.g, c.b, pA.borderAlpha)
    }
    readonly property color borderStrong: Qt.rgba(accent.r, accent.g, accent.b, 0.65)

    function alpha(c, a) { return Qt.rgba(c.r, c.g, c.b, a) }
    // Fills for the four surface families (each has its own opacity slider).
    readonly property color barFill:    alpha(surface, pA.barOpacity)
    readonly property color widgetFill: alpha(surface, pA.widgetOpacity)
    readonly property color popupFill:  alpha(surface, pA.popupOpacity)
    readonly property color lockFill:   alpha(surface, pA.lockOpacity)
    readonly property color hoverFill:  alpha(accent, 0.16)

    // ---------- shape ----------
    // pA.radius: 0 = sharp rectangle ... 1 = fully rounded pill, for any height.
    function radius(h) { return Math.max(0, Math.min(h / 2, pA.radius * h / 2)) }
    readonly property int borderPx: pA.borderPx

    // ---------- type ----------
    readonly property string font: pA.fontFamily
    readonly property string mono: pA.monoFamily
    readonly property string iconFont: pA.iconFont
    readonly property int fontSize: pA.fontSize
    readonly property int small: Math.round(fontSize * 0.85)
    readonly property int large: Math.round(fontSize * 1.4)
    readonly property int huge:  Math.round(fontSize * 3.2)

    // ---------- motion ----------
    // Bezier curves (x1, y1, x2, y2, 1, 1). No overshoot anywhere: motion glides in and settles.
    readonly property var easings: ({
        "Liquid":     [0.32, 0.72, 0.0, 1.0, 1.0, 1.0],   // default: gentle start, long glide, slow settle
        "Flow":       [0.2, 0.0, 0.0, 1.0, 1.0, 1.0],     // snappier: quick start, short landing
        "OutCubic":   [0.33, 1.0, 0.68, 1.0, 1.0, 1.0],
        "InOutCubic": [0.65, 0.0, 0.35, 1.0, 1.0, 1.0],
        "OutQuart":   [0.25, 1.0, 0.5, 1.0, 1.0, 1.0],
        "OutExpo":    [0.16, 1.0, 0.3, 1.0, 1.0, 1.0],
        "Linear":     [0.0, 0.0, 1.0, 1.0, 1.0, 1.0]
    })
    readonly property var curve: easings[pM.easing] !== undefined ? easings[pM.easing] : easings["Liquid"]
    // open / close pair used by popups: opening glides out, closing tucks back in faster
    readonly property var flowIn:  [0.25, 0.9, 0.2, 1.0, 1.0, 1.0]   // opening: soft, long settle
    readonly property var flowOut: [0.5, 0.0, 0.75, 0.0, 1.0, 1.0]   // closing: eases away, no tail
    readonly property int  baseMs: Math.max(1, Math.round(Number(pM.duration) || 340))
    readonly property bool animOn: pM.enabled !== false
    readonly property int  fast:   animOn ? Math.max(1, Math.round(baseMs * 0.55)) : 1
    readonly property int  normal: animOn ? baseMs : 1
    readonly property int  slow:   animOn ? baseMs * 2 : 1
    readonly property real hoverScale: animOn ? (Number(pM.hoverScale) || 1.04) : 1.0
}
