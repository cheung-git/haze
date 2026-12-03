pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.settings

// Auto-sleep: after N minutes with no keyboard/mouse activity Haze locks the screen and suspends,
// so the PC is never left on by accident. Paused while Keep awake is on, and while something
// (a fullscreen video, a game) holds a Wayland idle inhibitor.
// sleepNow() = lock first, then suspend, so you always wake up to the lock screen.
Singleton {
    id: root
    readonly property var cfg: SettingsManager.power
    readonly property bool enabled: cfg.idleEnabled
    readonly property int minutes: cfg.idleMinutes

    function setEnabled(on) { cfg.idleEnabled = on }
    function setMinutes(m) { cfg.idleMinutes = m }
    function sleepNow() { Ui.run("lock"); sleepT.start() }

    IdleMonitor {
        enabled: root.enabled
        timeout: root.minutes * 60
        respectInhibitors: true
        onIsIdleChanged: if (isIdle && !Awake.on) root.sleepNow()
    }
    Timer { id: sleepT; interval: 1200; onTriggered: Quickshell.execDetached(["systemctl", "suspend"]) }
}
