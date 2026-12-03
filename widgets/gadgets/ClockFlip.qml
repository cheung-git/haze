import QtQuick
import Quickshell
import qs.components
import qs.services
import qs.settings

Gadget {
    id: g
    implicitWidth: 260; implicitHeight: 110
    SystemClock { id: clk; precision: SystemClock.Minutes }
    readonly property string hs: SettingsManager.general.use24h ? Qt.formatTime(clk.date, "HH") : Qt.formatTime(clk.date, "hh")
    readonly property string ms: Qt.formatTime(clk.date, "mm")
    component Tile: Rectangle {
        property string d
        width: 48; height: 70; radius: 12
        color: Theme.alpha(Theme.surfaceTop, 0.85)
        HText { anchors.centerIn: parent; text: parent.d; font.pixelSize: 44; font.weight: Font.Medium }
        Rectangle { width: parent.width; height: 1.5; y: parent.height / 2; color: Theme.alpha(Theme.surface, 0.9) }
    }
    Row {
        anchors.centerIn: parent
        spacing: 6
        Tile { d: g.hs.charAt(0) } Tile { d: g.hs.charAt(1) }
        Item { width: 10; height: 1 }
        Tile { d: g.ms.charAt(0) } Tile { d: g.ms.charAt(1) }
    }
}
