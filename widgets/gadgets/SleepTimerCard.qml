import QtQuick
import qs.components
import qs.services

// Auto-sleep: lock + suspend after X minutes of inactivity.
Gadget {
    id: g
    implicitWidth: 230; implicitHeight: 196
    readonly property bool on: SleepTimer.enabled
    Column {
        anchors.centerIn: parent
        spacing: 10
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 70; height: 70; radius: 35
            color: g.on ? Theme.accent : Theme.surfaceTop
            border.width: 1; border.color: g.on ? Theme.accent : Theme.border
            Behavior on color { ColorAnimation { duration: Theme.normal } }
            scale: ma.pressed ? 0.94 : 1
            Behavior on scale { NumberAnimation { duration: Theme.fast } }
            Icon { anchors.centerIn: parent; glyph: ""; size: 26; color: g.on ? Theme.accentText : Theme.textDim }
            MouseArea { id: ma; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: SleepTimer.setEnabled(!g.on) }
        }
        HText { anchors.horizontalCenter: parent.horizontalCenter; font.weight: Font.DemiBold
                text: g.on ? "Sleeps after " + SleepTimer.minutes + " min idle" : "Auto-sleep off" }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter; spacing: 5
            Repeater { model: [5, 10, 15, 30, 60]
                delegate: HButton { required property int modelData; text: modelData + "m"; minHeight: 26; padding: 8
                                    selected: SleepTimer.minutes === modelData
                                    onClicked: { SleepTimer.setMinutes(modelData); if (!g.on) SleepTimer.setEnabled(true) } } }
        }
    }
}
