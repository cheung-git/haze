import QtQuick
import Quickshell
import qs.components
import qs.services
import qs.settings

// Big lock-screen clock in a soft pill; the colon breathes.
Item {
    id: c
    SystemClock { id: clk; precision: SystemClock.Seconds }
    implicitWidth: pill.width
    implicitHeight: pill.height
    width: implicitWidth; height: implicitHeight
    Rectangle {
        id: pill
        width: row.width + 96; height: col.height + 56
        radius: 56
        color: Theme.alpha(Theme.surface, 0.38)
        Column {
            id: col
            anchors.centerIn: parent
            spacing: 2
            Row {
                id: row
                anchors.horizontalCenter: parent.horizontalCenter
                HText { text: Qt.formatTime(clk.date, SettingsManager.general.use24h ? "HH" : "h"); font.pixelSize: 120; font.weight: Font.Light }
                HText { id: colon; text: ":"; font.pixelSize: 120; font.weight: Font.Light; color: Theme.accent
                        SequentialAnimation on opacity { loops: Animation.Infinite; running: Ui.locked
                            NumberAnimation { to: 0.25; duration: 900; easing.type: Easing.InOutSine }
                            NumberAnimation { to: 1.0;  duration: 900; easing.type: Easing.InOutSine } } }
                HText { text: Qt.formatTime(clk.date, "mm"); font.pixelSize: 120; font.weight: Font.Light }
            }
            HText { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDate(clk.date, "dddd, d MMMM")
                    color: Theme.accent; font.pixelSize: Theme.large; font.weight: Font.Medium }
        }
    }
}
