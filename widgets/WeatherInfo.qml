import QtQuick
import qs.components
import qs.services
import qs.settings

// Bar module: weather glyph + temperature. Click opens the forecast.
Item {
    readonly property bool wanted: SettingsManager.weather.enabled && Weather.loaded
    readonly property bool clickable: true
    implicitWidth: row.implicitWidth
    implicitHeight: 22
    Row {
        id: row
        anchors.centerIn: parent
        spacing: 7
        Icon { glyph: Weather.icon; size: 15; color: Theme.accent3 }
        HText { text: Math.round(Weather.temp) + "°"; font.family: Theme.mono }
    }
    function activate() { Ui.toggle("weather") }
}
