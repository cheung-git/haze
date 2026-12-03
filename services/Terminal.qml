pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services
import qs.settings

// Keeps your terminals in the wallpaper palette: pushes colours to every open terminal and
// to new ones (one marked line in your shell rc), and writes kitty/alacritty/foot/ghostty
// colour files to ~/.config/haze/terminal.
Singleton {
    id: root
    readonly property var cfg: SettingsManager.terminal
    readonly property bool enabled: cfg.enabled
    property string hookState: "off"

    function hex(c) {
        const h = v => ("0" + Math.round(v * 255).toString(16)).slice(-2)
        return "#" + h(c.r) + h(c.g) + h(c.b)
    }
    function bright(c) { return Qt.lighter(c, 1.3) }
    readonly property var palette: {
        const red = Theme.danger
        const green = Qt.hsla(0.36, 0.45, 0.62, 1)
        const yellow = Qt.hsla(0.12, 0.60, 0.68, 1)
        const blue = Theme.accent, mag = Theme.accent2, cyan = Theme.accent3
        const black = Qt.tint(Theme.surface, Qt.rgba(1, 1, 1, 0.12))
        const white = Theme.text
        const n = [black, red, green, yellow, blue, mag, cyan, white]
        const b = [Qt.tint(Theme.surface, Qt.rgba(1, 1, 1, 0.26)), bright(red), bright(green), bright(yellow),
                   bright(blue), bright(mag), bright(cyan), Qt.lighter(white, 1.1)]
        return n.concat(b).map(c => hex(c))
    }

    Process { id: proc }
    Process {
        id: hookProc
        stdout: StdioCollector { onStreamFinished: root.hookState = text.trim() }
    }
    function hook(mode) { hookProc.command = ["sh", Quickshell.shellPath("scripts/terminal.sh"), "hook", mode]; hookProc.running = true }
    function setHook(on) { cfg.hook = on; hook(on ? "on" : "off") }

    function apply() {
        if (!enabled || proc.running) { if (enabled) again.restart(); return }
        const args = ["sh", Quickshell.shellPath("scripts/terminal.sh"), "apply",
                      hex(Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 1)), hex(Theme.text), hex(Theme.accent),
                      hex(Theme.accentSoft)].concat(palette)
        proc.command = args
        proc.running = true
    }
    function rgb(c) { return Math.round(c.r * 255) + ";" + Math.round(c.g * 255) + ";" + Math.round(c.b * 255) }
    function applyPrompt() {
        if (promptProc.running) { promptAgain.restart(); return }
        const p = SettingsManager.terminal
        promptProc.command = ["sh", Quickshell.shellPath("scripts/terminal.sh"), "prompt",
                              (enabled && p.promptEnabled) ? "1" : "0", p.promptStyle, p.promptSymbol, p.promptName,
                              rgb(Theme.accent), rgb(Theme.accent2), rgb(Theme.accent3),
                              hex(Theme.accent), hex(Theme.accent2), hex(Theme.accent3)]
        promptProc.running = true
    }
    Process { id: promptProc }
    Timer { id: promptAgain; interval: 600; onTriggered: root.applyPrompt() }

    Timer { id: again; interval: 600; onTriggered: root.apply() }
    Timer { id: debounce; interval: 700; onTriggered: { root.apply(); root.applyPrompt() } }

    Connections {
        target: SettingsManager.terminal
        function onPromptEnabledChanged() { debounce.restart() }
        function onPromptStyleChanged() { debounce.restart() }
        function onPromptSymbolChanged() { debounce.restart() }
        function onPromptNameChanged() { debounce.restart() }
    }

    Connections {
        target: Theme
        function onAccentChanged() { debounce.restart() }
        function onSurfaceChanged() { debounce.restart() }
        function onTextChanged() { debounce.restart() }
        function onAccent2Changed() { debounce.restart() }
        function onAccent3Changed() { debounce.restart() }
    }
    onEnabledChanged: debounce.restart()

    // first run: apply, and wire the shell hook once (removable in Settings)
    Timer {
        interval: 2500; running: true
        onTriggered: {
            root.apply()
            root.applyPrompt()
            if (root.enabled && root.cfg.hook) root.hook("on"); else root.hook("status")
        }
    }
}
