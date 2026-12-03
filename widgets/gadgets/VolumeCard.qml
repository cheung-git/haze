import QtQuick
import qs.components
import qs.services

Gadget {
    implicitWidth: 240; implicitHeight: 90
    Row {
        anchors.centerIn: parent
        spacing: 14
        Icon { glyph: SystemStats.muted ? "" : ""; size: 18; color: SystemStats.muted ? Theme.danger : Theme.accent; anchors.verticalCenter: parent.verticalCenter
               MouseArea { anchors.fill: parent; anchors.margins: -8; cursorShape: Qt.PointingHandCursor; onClicked: SystemStats.toggleMute() } }
        HSlider { width: 130; anchors.verticalCenter: parent.verticalCenter; value: SystemStats.volume; onMoved: v => SystemStats.setVolume(v) }
        HText { text: Math.round(SystemStats.volume * 100) + "%"; mono: true; dim: true; anchors.verticalCenter: parent.verticalCenter; width: 36 }
    }
}
