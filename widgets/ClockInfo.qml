import QtQuick
import Quickshell
import qs.components
import qs.services
import qs.settings

// Bar module: time + date. Click opens the calendar. Also used by the desktop & lock screen.
Item {
    id: c
    readonly property bool wanted: true
    readonly property bool clickable: true
    property bool showDate: true

    implicitWidth: row.implicitWidth
    implicitHeight: 22

    SystemClock { id: clock; precision: SystemClock.Minutes }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 10
        HText {
            text: Qt.formatDateTime(clock.date, SettingsManager.general.use24h ? "HH:mm" : "h:mm AP")
            font.pixelSize: Theme.fontSize + 2
            font.weight: Font.DemiBold
            font.family: Theme.mono
        }
        Rectangle { visible: c.showDate; width: 1; height: 14; color: Theme.border; anchors.verticalCenter: parent.verticalCenter }
        HText {
            visible: c.showDate
            text: Qt.formatDateTime(clock.date, "ddd d MMM")
            dim: true
            font.pixelSize: Theme.small + 1
        }
    }
    function activate() { Ui.toggle("calendar") }
}
