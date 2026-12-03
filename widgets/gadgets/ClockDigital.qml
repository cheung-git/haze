import QtQuick
import Quickshell
import qs.components
import qs.services
import qs.settings

Gadget {
    implicitWidth: 230; implicitHeight: 120
    SystemClock { id: clk; precision: SystemClock.Minutes }
    Column {
        anchors.centerIn: parent
        spacing: 2
        HText { anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: 46; font.weight: Font.Light
                text: Qt.formatTime(clk.date, SettingsManager.general.use24h ? "HH:mm" : "h:mm") }
        HText { anchors.horizontalCenter: parent.horizontalCenter; color: Theme.accent; font.pixelSize: Theme.small + 1
                text: Qt.formatDate(clk.date, "dddd, d MMMM") }
    }
}
