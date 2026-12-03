pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import Quickshell.Services.Pipewire

// CPU / RAM / GPU / temperature (scripts/stats.sh), battery (UPower), volume (PipeWire).
Singleton {
    id: root

    // --- polled stats (only while something is watching: refcount via `watchers`) ---
    property int watchers: 0
    property real cpu: 0          // 0..1
    property real memory: 0       // 0..1
    property real memUsedGb: 0
    property real gpu: 0          // 0..1
    property int  temp: 0         // °C

    property real _prevTotal: 0
    property real _prevIdle: 0

    Process {
        id: poll
        command: ["sh", Quickshell.shellPath("scripts/stats.sh")]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = text.trim().split(" ").map(Number)
                if (p.length < 6) return
                const dTotal = p[0] - root._prevTotal
                const dIdle = p[1] - root._prevIdle
                if (root._prevTotal > 0 && dTotal > 0) root.cpu = 1 - dIdle / dTotal
                root._prevTotal = p[0]; root._prevIdle = p[1]
                root.memory = 1 - p[3] / p[2]
                root.memUsedGb = (p[2] - p[3]) / 1048576
                root.temp = p[4]
                root.gpu = p[5] / 100
            }
        }
    }
    Timer {
        interval: 2000; repeat: true; triggeredOnStart: true
        running: root.watchers > 0
        onTriggered: poll.running = true
    }

    // --- battery ---
    readonly property var battery: UPower.displayDevice
    readonly property bool hasBattery: battery && battery.isPresent && battery.isLaptopBattery
    readonly property real batteryLevel: hasBattery ? battery.percentage : 1      // 0..1
    readonly property bool charging: hasBattery && (battery.state === UPowerDeviceState.Charging
                                                    || battery.state === UPowerDeviceState.FullyCharged)

    // --- volume ---
    readonly property var sink: Pipewire.defaultAudioSink
    PwObjectTracker { objects: [root.sink] }
    readonly property real volume: sink && sink.audio ? sink.audio.volume : 0
    readonly property bool muted:  sink && sink.audio ? sink.audio.muted : false
    function setVolume(v) { if (sink && sink.audio) sink.audio.volume = Math.max(0, Math.min(1.5, v)) }
    function toggleMute() { if (sink && sink.audio) sink.audio.muted = !sink.audio.muted }
}
