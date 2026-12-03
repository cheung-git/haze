import QtQuick
import qs.components
import qs.services
import qs.settings

// Bar module: embedded visualizer (only when Cava location = "bar").
Item {
    readonly property bool wanted: SettingsManager.cava.enabled && SettingsManager.cava.location === "bar"
    readonly property bool clickable: false
    implicitWidth: viz.implicitWidth
    implicitHeight: 22
    CavaVisualizer {
        id: viz
        anchors.verticalCenter: parent.verticalCenter
        width: parent.implicitWidth
        height: 20
        active: parent.wanted
        implicitWidth: Math.round(bars * 5.5)
    }
}
