import QtQuick
import Quickshell
import qs.components
import qs.services

Gadget {
    implicitWidth: 130; implicitHeight: 150
    SystemClock { id: clk; precision: SystemClock.Minutes }
    Column {
        anchors.centerIn: parent
        spacing: 0
        HText { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDate(clk.date, "dddd").toUpperCase(); color: Theme.accent
                font.pixelSize: Theme.small; font.letterSpacing: 2; font.weight: Font.DemiBold }
        HText { anchors.horizontalCenter: parent.horizontalCenter; text: clk.date.getDate(); font.pixelSize: 64; font.weight: Font.Light }
        HText { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDate(clk.date, "MMMM"); dim: true }
    }
}
