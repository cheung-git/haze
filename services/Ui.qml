pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.settings

// Global UI state: which popup is open, on which screen, desktop edit mode.
Singleton {
    id: root

    // "", "launcher", "calendar", "weather", "settings", "notifications", "power"
    property string panel: ""
    property bool   editMode: false          // drag desktop widgets around
    property bool   locked: false
    property int    settingsPageReq: -1      // open Settings on this page (consumed on open)
    property string settingsQuery: ""        // Settings search text (lower-case)
    property bool   barRevealed: false       // used by auto-hide

    // Game mode: while a fullscreen app (a game) is focused Haze hides its desktop layer and stops
    // Cava, so it costs nothing and can't compete for GPU memory.
    property string openTray: ""             // widget tray currently opened on the desktop
    property string dropTray: ""             // tray a dragged widget is hovering over
    property bool   fullscreen: false
    readonly property bool gaming: SettingsManager.desktop.gamingMode || (SettingsManager.desktop.pauseInFullscreen && fullscreen)
    Connections {
        target: Hyprland
        function onRawEvent(ev) { if (ev.name === "fullscreen") root.fullscreen = (ev.data === "1") }
    }

    // Screen that should host popups (the one with focus). "" = first screen.
    readonly property string screenName: {
        if (Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") && Hyprland.focusedMonitor)
            return Hyprland.focusedMonitor.name
        return ""
    }
    function isTarget(screen) {
        if (!screen) return false
        if (panelScreen !== "") return screen.name === panelScreen
        if (screenName === "") return screen === Quickshell.screens[0]
        return screen.name === screenName
    }

    // Menus grow out of the pill that opened them. A bar item calls originFrom(item) just
    // before toggling; the rect is consumed by the next open.
    property var origin: null            // pending { x, y, w, h, screen }
    property var panelOrigin: null       // rect the open panel animates from
    property string panelScreen: ""

    function originFrom(item) {
        let p = item.parent, ctx = null
        while (p) { if (p.hazeCtx !== undefined) { ctx = p.hazeCtx; break } p = p.parent }
        if (!ctx) { origin = null; return }
        const m = item.mapToItem(null, 0, 0)
        origin = { x: m.x + ctx.x, y: m.y + ctx.y, w: item.width, h: item.height, screen: ctx.screen || "" }
    }
    // Menus always spring from the middle pill: use its rect if one registered, else a default.
    property var centerRect: null           // set by PillBar: { x, y, w, h, screen }
    function centerOrigin(screenW) {
        const c = centerRect
        if (c && c.w > 0) return { x: c.x, y: c.y, w: c.w, h: c.h }
        return { x: screenW / 2 - 70, y: SettingsManager.bar.margin, w: 140, h: SettingsManager.bar.height }
    }
    function _begin(name) {
        panelOrigin = origin; panelScreen = origin ? origin.screen : ""; origin = null
        panel = name
    }
    function open(name)   { _begin(name) }
    function close()      { panel = ""; origin = null }
    function toggle(name) { if (panel === name) panel = ""; else _begin(name) }

    // 15-second test lock that unlocks itself (for trying lock-screen settings safely)
    function previewLock() { panel = ""; locked = true; previewT.restart() }
    Timer { id: previewT; interval: 15000; onTriggered: root.locked = false }

    // Run one of the named actions (hot corners, IPC, bar buttons share this).
    function run(action) {
        switch (action) {
        case "launcher": case "calendar": case "weather": case "settings": case "notifications": case "power":
            toggle(action); break
        case "lock":     panel = ""; previewT.stop(); locked = true; break
        case "edit":     panel = ""; editMode = !editMode; break
        default: break
        }
    }
}
