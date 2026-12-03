pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.settings

// Wallpaper rotation: every N minutes (Settings > General > Wallpaper) pick the next image.
Singleton {
    id: root
    readonly property var g: SettingsManager.general
    readonly property string dir: g.wallpaperDir || Quickshell.env("HOME") + "/.local/share/haze/wallpapers"
    property bool _apply: false
    property bool _random: false
    property var files: []                       // every wallpaper found (used by the lock screen too)

    // at login: copy the bundled wallpapers into place and (optionally) start on a random one
    Timer {
        id: boot; interval: 700; running: true
        onTriggered: { if (root.g.randomStart || root.g.wallpaper === "") { root._apply = true; root._random = true } scan.running = true }
    }

    function next() { _apply = true; scan.running = true }

    Timer {
        interval: Math.max(1, root.g.rotateMinutes) * 60000
        running: root.g.rotateEnabled && !Ui.gaming
        repeat: true
        onTriggered: root.next()
    }

    Process {
        id: scan
        command: ["sh", "-c", "mkdir -p \"$1\"; cp -n \"$2\"/* \"$1\"/ 2>/dev/null; find \"$1\" -maxdepth 2 -type f \\( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \\) | sort",
                  "sh", root.dir, Quickshell.shellPath("wallpapers")]
        stdout: StdioCollector { onStreamFinished: {
            const l = text.trim() === "" ? [] : text.trim().split("\n")
            root.files = l
            const apply = root._apply, rnd = root._random || root.g.rotateShuffle
            root._apply = false; root._random = false
            if (!apply || l.length === 0) return
            const cur = root.g.wallpaper
            if (rnd) {
                const others = l.length > 1 ? l.filter(p => p !== cur) : l
                root.g.wallpaper = others[Math.floor(Math.random() * others.length)]
            } else {
                const i = l.indexOf(cur)
                root.g.wallpaper = l[(i + 1) % l.length]
            }
        } }
    }
}
