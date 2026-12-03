import QtQuick
import qs.components
import qs.services
import qs.settings

Gadget {
    implicitWidth: 220; implicitHeight: 130
    Row {
        anchors.centerIn: parent
        spacing: 16
        Icon { glyph: Weather.icon; size: 40; color: Theme.accent; anchors.verticalCenter: parent.verticalCenter }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            HText { text: Weather.loaded ? Math.round(Weather.temp) + "°" : "–"; font.pixelSize: 40; font.weight: Font.Light }
            HText { text: Weather.loaded ? Weather.desc : "Loading…"; dim: true; font.pixelSize: Theme.small }
            HText { text: SettingsManager.weather.city; color: Theme.accent; font.pixelSize: Theme.small - 1 }
        }
    }
}
