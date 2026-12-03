import QtQuick
import Quickshell
import qs.components
import qs.services

Gadget {
    id: g
    implicitWidth: 230; implicitHeight: 244
    SystemClock { id: clk; precision: SystemClock.Seconds }
    readonly property bool isFocus: (cfg.phase || "focus") === "focus"
    readonly property int total: (isFocus ? (cfg.isFocusMin || 25) : (cfg.breakMin || 5)) * 60
    readonly property bool running: (cfg.endAt || 0) > 0
    readonly property real now: clk.date.getTime()
    readonly property real remaining: running ? Math.max(0, (cfg.endAt - now) / 1000) : (cfg.left > 0 ? cfg.left : total)
    property bool fired: false
    function mmss(s) { s = Math.ceil(s); return pad(Math.floor(s / 60)) + ":" + pad(s % 60) }
    function next(notify) {
        const wasFocus = isFocus
        if (notify) Gadgets.ring(wasFocus ? "Focus session done" : "Break over", wasFocus ? "Take a short break." : "Back to focus.")
        save({ phase: wasFocus ? "break" : "focus", endAt: 0, left: 0, count: (cfg.count || 0) + (wasFocus ? 1 : 0) })
    }
    onRemainingChanged: if (running && remaining <= 0 && !fired) { fired = true; next(true) }
    onRunningChanged: if (running) fired = false

    Column {
        anchors.centerIn: parent
        spacing: 10
        Row {
            anchors.horizontalCenter: parent.horizontalCenter; spacing: 8
            Icon { glyph: g.isFocus ? "\uf02d" : "\uf0f4"; size: 16; color: g.isFocus ? Theme.accent : Theme.accent2; anchors.verticalCenter: parent.verticalCenter }
            HText { text: g.isFocus ? "Study" : "Break"; dim: true; anchors.verticalCenter: parent.verticalCenter }
        }
        RingGauge { anchors.horizontalCenter: parent.horizontalCenter; size: 100; value: g.remaining / g.total
                    text: g.mmss(g.remaining); caption: ""; color: g.isFocus ? Theme.accent : Theme.accent2 }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter; spacing: 8
            HButton { primary: true; text: g.running ? "Pause" : "Start"; minHeight: 30
                      onClicked: g.running ? g.save({ endAt: 0, left: g.remaining }) : g.save({ endAt: Date.now() + g.remaining * 1000, left: 0 }) }
            HButton { text: "Skip"; minHeight: 30; onClicked: g.next(false) }
        }
        HText { anchors.horizontalCenter: parent.horizontalCenter; dim: true; font.pixelSize: Theme.small - 1
                text: (g.cfg.count || 0) + " sessions done" }
    }
}
