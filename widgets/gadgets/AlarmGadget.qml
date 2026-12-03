import QtQuick
import Quickshell
import qs.components
import qs.services

Gadget {
    id: g
    implicitWidth: 230; implicitHeight: 160
    SystemClock { id: clk; precision: SystemClock.Minutes }
    readonly property string time: cfg.time || "07:30"
    readonly property bool on: cfg.on === true
    readonly property int hh: parseInt(time.split(":")[0])
    readonly property int mm: parseInt(time.split(":")[1])
    property string lastFired: ""
    function set(h, m) { g.save({ time: pad((h + 24) % 24) + ":" + pad((m + 60) % 60) }) }
    onTimeChanged: lastFired = ""
    Connections { target: clk
        function onDateChanged() {
            const key = Qt.formatDateTime(clk.date, "yyyyMMddHHmm")
            if (g.on && Qt.formatTime(clk.date, "HH:mm") === g.time && g.lastFired !== key) {
                g.lastFired = key
                Gadgets.ring("Alarm", "It's " + g.time)
            }
        } }

    component Step: Column {
        property int v; property string txt; signal up(); signal down()
        spacing: 0
        Icon { glyph: ""; size: 11; color: Theme.textDim; anchors.horizontalCenter: parent.horizontalCenter
               MouseArea { anchors.fill: parent; anchors.margins: -8; cursorShape: Qt.PointingHandCursor; onClicked: parent.parent.up() } }
        HText { text: parent.txt; font.pixelSize: 38; font.weight: Font.Light; anchors.horizontalCenter: parent.horizontalCenter }
        Icon { glyph: ""; size: 11; color: Theme.textDim; anchors.horizontalCenter: parent.horizontalCenter
               MouseArea { anchors.fill: parent; anchors.margins: -8; cursorShape: Qt.PointingHandCursor; onClicked: parent.parent.down() } }
    }
    Column {
        anchors.centerIn: parent
        spacing: 10
        Row {
            anchors.horizontalCenter: parent.horizontalCenter; spacing: 6
            Step { v: g.hh; txt: g.pad(g.hh); onUp: g.set(g.hh + 1, g.mm); onDown: g.set(g.hh - 1, g.mm) }
            HText { text: ":"; font.pixelSize: 34; anchors.verticalCenter: parent.verticalCenter; dim: true }
            Step { v: g.mm; txt: g.pad(g.mm); onUp: g.set(g.hh, g.mm + 5); onDown: g.set(g.hh, g.mm - 5) }
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter; spacing: 10
            Icon { glyph: ""; size: 14; color: g.on ? Theme.accent : Theme.textDim; anchors.verticalCenter: parent.verticalCenter }
            Toggle { checked: g.on; onToggled: v => g.save({ on: v }) }
        }
    }
}
