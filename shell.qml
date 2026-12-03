//@ pragma UseQApplication
//@ pragma Env QS_NO_RELOAD_POPUP=1
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services
import qs.settings
import qs.windows

// Haze - entry point.   Launch:  qs -c haze      (or: qs -p /path/to/haze)
// Everything is per-screen via Variants; popups only open on the focused screen.
ShellRoot {
    id: root

    // Debug: HAZE_OFF=desktop,bar,panels,corners,lock qs -c haze   (skips those parts)
    function skip(n) { return (Quickshell.env("HAZE_OFF") || "").split(",").indexOf(n) >= 0 }
    readonly property var screensFor: n => skip(n) ? [] : Quickshell.screens

    // touch the singletons so they start (palette, settings, weather)
    Component.onCompleted: { HazePalette.schedule(); Weather.refresh(); Notifs.count; Wallpapers.dir; Terminal.enabled; SleepTimer.enabled }

    Variants { model: root.screensFor("desktop"); Desktop { } }
    Variants { model: root.screensFor("bar"); PillBar { } }

    Variants {
        model: root.screensFor("panels")
        delegate: Scope {
            id: perScreen
            required property var modelData
            readonly property bool here: Ui.isTarget(modelData)
            Launcher        { screen: perScreen.modelData; open: Ui.panel === "launcher" && perScreen.here }
            CalendarPanel   { screen: perScreen.modelData; open: Ui.panel === "calendar" && perScreen.here }
            WeatherPanel    { screen: perScreen.modelData; open: Ui.panel === "weather"  && perScreen.here }
            SettingsApp     { screen: perScreen.modelData; open: Ui.panel === "settings" && perScreen.here }
            PowerMenu       { screen: perScreen.modelData; open: Ui.panel === "power"    && perScreen.here }
            NotificationPanel { screen: perScreen.modelData; open: Ui.panel === "notifications" && perScreen.here }
        }
    }

    Loader { active: !root.skip("panels"); sourceComponent: NotifPopups { } }
    Loader { active: !root.skip("corners"); sourceComponent: HotCorners { } }
    Loader { active: !root.skip("lock"); sourceComponent: LockScreen { } }

    // qs -c haze ipc call haze <function>
    IpcHandler {
        target: "haze"
        function launcher(): void { Ui.toggle("launcher") }
        function calendar(): void { Ui.toggle("calendar") }
        function weather(): void  { Ui.toggle("weather") }
        function settings(): void { Ui.toggle("settings") }
        function power(): void    { Ui.toggle("power") }
        function notifications(): void { Ui.toggle("notifications") }
        function dnd(): void      { SettingsManager.notify.dnd = !SettingsManager.notify.dnd }
        function lock(): void     { Ui.run("lock") }
        function sleepTimer(minutes: int): void { if (minutes > 0) { SleepTimer.setMinutes(minutes); SleepTimer.setEnabled(true) } else SleepTimer.setEnabled(false) }
        function edit(): void     { Ui.editMode = !Ui.editMode }
        function nextWallpaper(): void { Wallpapers.next() }
        function wallpaper(path: string): void { SettingsManager.general.wallpaper = path }
    }
}
