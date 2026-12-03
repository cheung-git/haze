import QtQuick
import qs.components
import qs.services

Gadget {
    implicitWidth: 170; implicitHeight: 130
    Column {
        anchors.centerIn: parent
        spacing: 2
        RingGauge { anchors.horizontalCenter: parent.horizontalCenter; size: 70; value: SystemStats.batteryLevel
                    text: Math.round(SystemStats.batteryLevel * 100) + "%"; caption: SystemStats.hasBattery ? (SystemStats.charging ? "CHARGING" : "BATTERY") : "AC POWER"
                    color: SystemStats.batteryLevel < 0.2 && !SystemStats.charging ? Theme.danger : Theme.accent }
    }
}
