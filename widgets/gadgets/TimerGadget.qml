import QtQuick
import Quickshell
import qs.components
import qs.services

Gadget {
    id: g
    implicitWidth: 230; implicitHeight: 210
    SystemClock { id: clk; precision: SystemClock.Seconds }
    readonly property int dur: cfg.dur || 300
    readonly property bool running: (cfg.endAt || 0) > 0
    readonly property real now: clk.date.getTime()
    readonly property real remaining: running ? Math.max(0, (cfg.endAt - now) / 1000) : (cfg.left > 0 ? cfg.left : dur)
    property bool fired: false
    onRemainingChanged: if (running && remaining <= 0 && !fired) { fired = true; Gadgets.ring("Timer finished", "Your " + Math.round(dur / 60) + " minute timer is done."); save({ endAt: 0, left: 0 }) }
    onRunningChanged: if (running) fired = false
    function mmss(s) { s = Math.ceil(s); return pad(Math.floor(s / 60)) + ":" + pad(s % 60) }

    Column {
        anchors.centerIn: parent
        spacing: 10
        RingGauge { anchors.horizontalCenter: parent.horizontalCenter; size: 92; value: g.remaining / g.dur; text: g.mmss(g.remaining); caption: "TIMER" }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter; spacing: 6
            visible: !g.running
            Repeater { model: [1, 5, 10, 25]
                delegate: HButton { required property int modelData; text: modelData + "m"; minHeight: 26; padding: 9
                                    selected: g.dur === modelData * 60; onClicked: g.save({ dur: modelData * 60, left: 0 }) } }
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter; spacing: 8
            HButton { primary: true; text: g.running ? "Pause" : "Start"; minHeight: 30
                      onClicked: g.running ? g.save({ endAt: 0, left: g.remaining }) : g.save({ endAt: Date.now() + g.remaining * 1000, left: 0 }) }
            HButton { text: "Reset"; minHeight: 30; onClicked: g.save({ endAt: 0, left: 0 }) }
        }
    }
}
