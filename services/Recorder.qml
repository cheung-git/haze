pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Screen recording with wf-recorder into ~/Videos/Screen Recordings.
// Needs: sudo dnf install wf-recorder slurp
Singleton {
    id: root
    property bool recording: false
    property bool area: false
    property bool audio: false
    property real startedAt: 0
    property real now: Date.now()
    property string file: ""
    property string status: ""                   // shown in the widget (errors, saved file)
    readonly property real elapsed: recording ? Math.max(0, (now - startedAt) / 1000) : 0

    function start(area, audio) {
        if (recording || proc.running) return
        root.area = area; root.audio = audio; status = ""
        proc.running = true
    }
    function stop() { if (proc.running) stopper.running = true }
    function toggle(area, audio) { if (recording) stop(); else start(area, audio) }

    Timer { interval: 1000; repeat: true; running: root.recording; onTriggered: root.now = Date.now() }
    Process { id: stopper; command: ["pkill", "-INT", "-x", "wf-recorder"] }

    Process {
        id: proc
        environment: ({ HAZE_REC_AREA: root.area ? "1" : "0", HAZE_REC_AUDIO: root.audio ? "1" : "0" })
        command: ["sh", "-c", `
command -v wf-recorder >/dev/null || exit 127
d="$HOME/Videos/Screen Recordings"; mkdir -p "$d"
f="$d/Recording $(date +%Y-%m-%d_%H-%M-%S).mp4"
set -- -f "$f"
if [ "$HAZE_REC_AREA" = 1 ]; then
  command -v slurp >/dev/null || exit 126
  g=$(slurp) || exit 0
  set -- "$@" -g "$g"
else
  o=$(hyprctl monitors 2>/dev/null | awk '/^Monitor/{n=$2} /focused: yes/{print n}')
  [ -n "$o" ] && set -- "$@" -o "$o"
fi
[ "$HAZE_REC_AUDIO" = 1 ] && set -- "$@" --audio
echo "REC $f"
exec wf-recorder "$@"
`]
        stdout: SplitParser {
            onRead: line => {
                if (line.indexOf("REC ") === 0) {
                    root.file = line.slice(4); root.startedAt = Date.now(); root.now = root.startedAt; root.recording = true
                }
            }
        }
        onExited: code => {
            const was = root.recording
            root.recording = false
            if (code === 127) root.status = "Install wf-recorder"
            else if (code === 126) root.status = "Install slurp"
            else if (was) {
                root.status = "Saved"
                Quickshell.execDetached(["notify-send", "-a", "Haze", "Recording saved", root.file])
            }
        }
    }
}
