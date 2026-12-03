import QtQuick
import Quickshell
import qs.components
import qs.services
import qs.settings

// Bar module: shows running timers, stopwatches, Pomodoros and enabled alarms from your desktop widgets.
Item {
    id: m
    SystemClock { id: clk; precision: SystemClock.Seconds }

    readonly property var entries: {
        const nowMs = clk.date.getTime()
        const out = []
        const ids = SettingsManager.widgetIds
        function pad(n) { return (n < 10 ? "0" : "") + n }
        function mmss(s) { s = Math.max(0, Math.ceil(s)); return pad(Math.floor(s / 60)) + ":" + pad(s % 60) }
        for (let i = 0; i < ids.length; i++) {
            const c = SettingsManager.widgetCfg(ids[i])
            if (c.type === "timer" && c.endAt > 0)
                out.push({ g: "\uf252", t: mmss((c.endAt - nowMs) / 1000) })
            else if (c.type === "pomodoro" && c.endAt > 0)
                out.push({ g: c.phase === "break" ? "\uf0f4" : "\uf02d", t: (c.phase === "break" ? "Break " : "Study ") + mmss((c.endAt - nowMs) / 1000) })
            else if (c.type === "stopwatch" && c.startAt > 0) {
                const s = Math.floor(((c.acc || 0) + nowMs - c.startAt) / 1000)
                out.push({ g: "\uf2f2", t: Math.floor(s / 60) + ":" + pad(s % 60) })
            } else if (c.type === "alarm" && c.on === true)
                out.push({ g: "\uf0f3", t: c.time || "07:30" })
        }
        if (Awake.on) out.push({ g: "\uf0f4", t: Awake.endAt > 0 ? "Awake " + mmss(Awake.remaining) : "Awake" })
        if (Recorder.recording) out.push({ g: "\uf03d", t: "Rec " + mmss(Recorder.elapsed) })
        return out
    }

    readonly property bool wanted: entries.length > 0
    readonly property bool clickable: false
    implicitWidth: row.implicitWidth
    implicitHeight: 22

    Row {
        id: row
        anchors.verticalCenter: parent.verticalCenter
        spacing: 14
        Repeater {
            model: m.entries
            delegate: Row {
                required property var modelData
                spacing: 6
                Icon { glyph: modelData.g; size: 12; color: Theme.accent; anchors.verticalCenter: parent.verticalCenter }
                HText { text: modelData.t; mono: true; font.pixelSize: Theme.small + 1; anchors.verticalCenter: parent.verticalCenter }
            }
        }
    }
}
