import QtQuick
import Quickshell
import qs.components
import qs.services

OverlayCard {
    cardWidth: 500; cardHeight: 156; ns: "haze-power"; scrim: 0.45
    onDismissed: Ui.close()
    Row {
        anchors.centerIn: parent; spacing: 16
        Repeater {
            model: [
                { g: "", t: "Lock",    a: () => Ui.run("lock") },
                { g: "", t: "Log out", a: () => Quickshell.execDetached(["loginctl", "terminate-user", Quickshell.env("USER")]) },
                { g: "", t: "Suspend", a: () => SleepTimer.sleepNow() },
                { g: "", t: "Reboot",  a: () => Quickshell.execDetached(["systemctl", "reboot"]) },
                { g: "", t: "Off",     a: () => Quickshell.execDetached(["systemctl", "poweroff"]) }
            ]
            delegate: PillWidget {
                required property var modelData
                family: "widget"; interactive: true; minHeight: 86; padding: 0; width: 80
                onClicked: { Ui.close(); modelData.a() }
                Column { spacing: 6
                    Icon { anchors.horizontalCenter: parent.horizontalCenter; glyph: modelData.g; size: 24; color: Theme.accent }
                    HText { text: modelData.t; font.pixelSize: Theme.small; dim: true } }
            }
        }
    }
}
