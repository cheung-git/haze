import QtQuick
import Quickshell
import Quickshell.Io
import qs.services
import qs.settings

// Cava backend + renderer in one component.
//
// Backend: spawns `cava` with a generated config that writes raw ASCII frames to stdout
//          ("12;55;80;...\n" with values 0..100). We read them through Quickshell's
//          SplitParser and expose them as `values` (array of 0..1 reals).
// Frontend: bars / mirror / dots, coloured with a palette-driven gradient.
//
// The process only runs while `active` is true (set it from the parent: e.g. a popup being
// open, or the bar being visible), so nothing is burning CPU while hidden.
//
//   CavaVisualizer { width: 160; height: 28 }                    // in the bar
//   CavaVisualizer { width: 260; height: 70; active: Ui.panel === "cava" }
Item {
    id: cv

    readonly property var pC: SettingsManager.cava
    property bool active: true
    property int bars: pC.bars
    property string style: pC.style
    property color colorFrom: pC.gradientFrom !== "" ? pC.gradientFrom : Theme.accent
    property color colorTo:   pC.gradientTo   !== "" ? pC.gradientTo   : Theme.accent3
    property real minBar: 3

    property var values: []
    // backend auto-fallback: Fedora's cava may lack PipeWire support, so try pulse (which
    // PipeWire serves too) when the first method dies without producing any frames.
    readonly property var methods: ["pulse", "pipewire", "alsa", "sndio"]
    property int methodIdx: 0
    property string lastError: ""
    property bool gotFrame: false
    property string status: "starting"      // starting | live | no cava | no audio backend
    readonly property int instanceId: Math.floor(Math.random() * 1e9)

    implicitWidth: bars * 7
    implicitHeight: 28

    // ---------------- backend ----------------
    readonly property string config: [
        "[general]",
        "bars = " + bars,
        "framerate = " + pC.framerate,
        "sensitivity = " + pC.sensitivity,
        "autosens = 1",
        "[input]",
        "method = " + methods[methodIdx],
        "source = " + pC.source,
        "[output]",
        "method = raw",
        "raw_target = /dev/stdout",
        "data_format = ascii",
        "ascii_max_range = 100",
        "bar_delimiter = 59",
        "frame_delimiter = 10",
        "[smoothing]",
        "noise_reduction = " + pC.smoothing
    ].join("\n")

    property bool _restarting: false
    onActiveChanged: if (active) { gotFrame = false; methodIdx = 0; status = "starting" }
    onConfigChanged: { _restarting = true; restartTimer.restart() }
    Timer { id: restartTimer; interval: 200; onTriggered: cv._restarting = false }

    Process {
        id: proc
        running: cv.active && cv.pC.enabled && !cv._restarting && !Ui.gaming
        command: ["sh", "-c",
                  'f="${XDG_RUNTIME_DIR:-/tmp}/haze-cava-$HAZE_CAVA_ID.conf"; '
                  + 'printf "%s\\n" "$HAZE_CAVA_CFG" > "$f"; '
                  + 'h="${XDG_RUNTIME_DIR:-/tmp}/haze-cava-home"; mkdir -p "$h"; '   // ignore ~/.config/cava from older setups
                  + 'exec env XDG_CONFIG_HOME="$h" cava -p "$f"']
        environment: ({ HAZE_CAVA_CFG: cv.config, HAZE_CAVA_ID: "" + cv.instanceId })
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: data => {
                if (!cv.gotFrame) { cv.gotFrame = true; cv.status = "live" }
                const parts = data.split(";")
                const out = new Array(cv.bars)
                for (let i = 0; i < cv.bars; i++) out[i] = (parseInt(parts[i]) || 0) / 100
                cv.values = out
            }
        }
        stderr: SplitParser { onRead: d => { if (d.trim() !== "") { cv.lastError = d.trim(); if (d.indexOf("without") < 0) console.warn("Haze cava:", d) } } }
        onExited: code => {
            cv.values = []
            if (!cv.active || !cv.pC.enabled) return
            if (code === 127) { cv.status = "no cava"; return }
            if (!cv.gotFrame && cv.methodIdx < cv.methods.length - 1) { cv.methodIdx++; cv._restarting = true; restartTimer.restart() }
            else if (!cv.gotFrame) cv.status = "failed: " + (cv.lastError || "no audio backend")
        }
    }

    // ---------------- renderer ----------------
    function mix(a, b, t) {
        return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, 1)
    }

    Row {
        anchors.fill: parent
        spacing: Math.max(1, (cv.width / cv.bars) * cv.pC.barSpacing)

        Repeater {
            model: cv.bars
            delegate: Item {
                id: slot
                required property int index
                readonly property real v: cv.values.length > index ? cv.values[index] : 0
                width: (cv.width - parent.spacing * (cv.bars - 1)) / cv.bars
                height: cv.height
                readonly property color tone: cv.mix(cv.colorFrom, cv.colorTo, cv.bars > 1 ? index / (cv.bars - 1) : 0)

                Rectangle {
                    readonly property real h: Math.max(cv.minBar, slot.v * slot.height)
                    width: cv.style === "dots" ? Math.min(slot.width, 6) : slot.width
                    height: cv.style === "dots" ? width : h
                    radius: width / 2
                    color: slot.tone
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: cv.style === "mirror" ? (slot.height - height) / 2
                     : cv.style === "dots"   ? slot.height - h
                     : slot.height - height
                    Behavior on height { enabled: cv.style !== "dots"; NumberAnimation { duration: 55 } }
                    Behavior on y { NumberAnimation { duration: 55 } }
                    Behavior on color { ColorAnimation { duration: 300 } }
                }
            }
        }
    }
}
