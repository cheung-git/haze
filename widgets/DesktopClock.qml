import QtQuick
import Quickshell
import qs.components
import qs.services
import qs.settings

// Big centred clock for the desktop / lock screen. `size` scales everything.
Column {
    id: c
    property real size: 1.0
    property bool showDate: true
    spacing: 4
    SystemClock { id: clock; precision: SystemClock.Seconds }
    HText {
        anchors.horizontalCenter: parent.horizontalCenter
        text: Qt.formatTime(clock.date, SettingsManager.general.use24h ? "HH:mm" : "h:mm AP")
        font.pixelSize: Math.round((Theme.fontSize + 5) * c.size)
        font.weight: Font.DemiBold
        mono: true
    }
    HText {
        visible: c.showDate
        anchors.horizontalCenter: parent.horizontalCenter
        text: Qt.formatDate(clock.date, "dddd, d MMMM")
        dim: true
        font.pixelSize: Math.round(Theme.small * c.size)
    }
}
