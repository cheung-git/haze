pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Keep awake (like KeepingYouAwake / Amphetamine): while on, a systemd idle+sleep inhibitor is held
// (hypridle and friends respect it, so no idle lock or auto-suspend), and Haze's sleep timer is
// paused. Optional auto-off after N minutes. The inhibitor lives only as long as Haze does.
Singleton {
    id: root
    property bool on: false
    property real endAt: 0                       // 0 = until you turn it off
    property real now: Date.now()
    readonly property real remaining: on && endAt > 0 ? Math.max(0, (endAt - now) / 1000) : 0

    function start(minutes) { on = true; endAt = minutes > 0 ? Date.now() + minutes * 60000 : 0; now = Date.now() }
    function stop() { on = false; endAt = 0 }
    function toggle(minutes) { if (on) stop(); else start(minutes) }

    Timer {
        interval: 1000; repeat: true; running: root.on && root.endAt > 0
        onTriggered: { root.now = Date.now(); if (root.now >= root.endAt) root.stop() }
    }

    Process {
        running: root.on
        stdinEnabled: true                       // closing stdin (stop / Haze exit) ends the inhibitor
        command: ["systemd-inhibit", "--what=idle:sleep", "--who=Haze", "--why=Keep awake", "--mode=block", "sh", "-c", "cat > /dev/null"]
    }
}
