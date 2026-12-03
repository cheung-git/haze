import QtQuick
import qs.components
import qs.services

Gadget {
    id: g
    implicitWidth: 230; implicitHeight: 150
    readonly property bool running: (cfg.startAt || 0) > 0
    property real nowMs: Date.now()
    Timer { interval: 50; running: g.running; repeat: true; onTriggered: g.nowMs = Date.now() }
    readonly property real elapsed: (cfg.acc || 0) + (running ? nowMs - cfg.startAt : 0)
    function fmt(ms) {
        const t = Math.floor(ms / 10), cs = t % 100, s = Math.floor(t / 100) % 60, m = Math.floor(t / 6000)
        return pad(m) + ":" + pad(s) + "." + pad(cs)
    }
    Column {
        anchors.centerIn: parent
        spacing: 12
        HText { anchors.horizontalCenter: parent.horizontalCenter; text: g.fmt(g.elapsed); mono: true; font.pixelSize: 36; font.weight: Font.Light }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter; spacing: 8
            HButton { primary: true; text: g.running ? "Stop" : "Start"; minHeight: 30
                      onClicked: { g.nowMs = Date.now(); g.running ? g.save({ startAt: 0, acc: g.elapsed }) : g.save({ startAt: Date.now() }) } }
            HButton { text: "Reset"; minHeight: 30; onClicked: g.save({ startAt: 0, acc: 0 }) }
        }
    }
}
