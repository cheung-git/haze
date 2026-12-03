import QtQuick
import Quickshell
import qs.components
import qs.services
import qs.settings

Gadget {
    implicitWidth: 170; implicitHeight: 230
    SystemClock { id: clk; precision: SystemClock.Minutes }
    Column {
        anchors.centerIn: parent
        spacing: -14
        HText { anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: 92; font.weight: Font.ExtraLight
                text: Qt.formatTime(clk.date, SettingsManager.general.use24h ? "HH" : "hh") }
        HText { anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: 92; font.weight: Font.ExtraLight; color: Theme.accent
                text: Qt.formatTime(clk.date, "mm") }
    }
}
