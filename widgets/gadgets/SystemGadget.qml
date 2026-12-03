import QtQuick
import qs.components
import qs.services
import qs.settings

// CPU / memory / GPU / temperature / battery as rings or as lines (pick in Settings > Widgets).
Gadget {
    id: g
    readonly property bool rings: (cfg.style || "lines") === "rings"
    Component.onCompleted: SystemStats.watchers++
    Component.onDestruction: SystemStats.watchers--

    implicitWidth: rings ? ringRow.implicitWidth + 44 : 240
    implicitHeight: rings ? 128 : lines.implicitHeight + 40

    component Meter: Item {
        id: r
        property string label
        property string value
        property string glyph
        property real fraction: 0
        readonly property bool hot: fraction > 0.85
        width: 196; height: 40
        Row {
            spacing: 8
            Icon { glyph: r.glyph; size: 12; color: r.hot ? Theme.danger : Theme.accent; anchors.verticalCenter: parent.verticalCenter }
            HText { text: r.label; dim: true; font.pixelSize: Theme.small - 1; font.letterSpacing: 1.2; anchors.verticalCenter: parent.verticalCenter }
        }
        HText { text: r.value; anchors.right: parent.right; font.pixelSize: Theme.small + 2; font.weight: Font.Medium; mono: true }
        Rectangle {
            y: 26; width: parent.width; height: 6; radius: 3
            color: Theme.alpha(Theme.textDim, 0.18)
            Rectangle {
                height: parent.height; radius: 3
                width: Math.max(parent.height, parent.width * Math.max(0, Math.min(1, r.fraction)))
                color: r.hot ? Theme.danger : Theme.accent
                Behavior on width { NumberAnimation { duration: Theme.slow; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve } }
            }
        }
    }

    Column {
        id: lines
        visible: !g.rings
        anchors.left: parent.left; anchors.leftMargin: 22
        anchors.top: parent.top; anchors.topMargin: 20
        spacing: 10
        Meter { glyph: ""; label: "BATTERY"; fraction: SystemStats.batteryLevel; value: Math.round(SystemStats.batteryLevel * 100) + "%"; visible: SystemStats.hasBattery }
        Meter { glyph: ""; label: "TEMP";   fraction: SystemStats.temp / 100; value: SystemStats.temp + "°" }
        Meter { glyph: ""; label: "MEMORY"; fraction: SystemStats.memory;     value: SystemStats.memUsedGb.toFixed(1) + "G" }
        Meter { glyph: ""; label: "CPU";    fraction: SystemStats.cpu;        value: Math.round(SystemStats.cpu * 100) + "%" }
        Meter { glyph: ""; label: "GPU";    fraction: SystemStats.gpu;        value: Math.round(SystemStats.gpu * 100) + "%" }
    }
    Row {
        id: ringRow
        visible: g.rings
        anchors.centerIn: parent
        spacing: 18
        RingGauge { size: 62; value: SystemStats.cpu;    text: Math.round(SystemStats.cpu * 100) + "%";    caption: "CPU" }
        RingGauge { size: 62; value: SystemStats.memory; text: Math.round(SystemStats.memory * 100) + "%"; caption: "MEM"; color: Theme.accent2 }
        RingGauge { size: 62; value: SystemStats.gpu;    text: Math.round(SystemStats.gpu * 100) + "%";    caption: "GPU"; color: Theme.accent3 }
        RingGauge { size: 62; visible: SystemStats.hasBattery; value: SystemStats.batteryLevel; text: Math.round(SystemStats.batteryLevel * 100) + "%"; caption: "BAT"; color: Theme.accent }
    }
}
