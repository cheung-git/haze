import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.settings

// Four 3px hover zones. Each runs the action chosen in Settings > Corners (after a short dwell).
Scope {
    Variants {
        model: Quickshell.screens
        delegate: Scope {
            id: sc
            required property var modelData
            Variants {
                model: [
                    { k: "topLeft", t: true, l: true }, { k: "topRight", t: true, l: false },
                    { k: "bottomLeft", t: false, l: true }, { k: "bottomRight", t: false, l: false }
                ]
                delegate: PanelWindow {
                    id: c
                    required property var modelData
                    screen: sc.modelData
                    readonly property string action: SettingsManager.corners[modelData.k]
                    visible: SettingsManager.corners.enabled && action !== "none"
                    color: "transparent"
                    implicitWidth: 6; implicitHeight: 6
                    anchors { top: modelData.t; bottom: !modelData.t; left: modelData.l; right: !modelData.l }
                    exclusionMode: ExclusionMode.Ignore
                    WlrLayershell.layer: WlrLayer.Overlay
                    WlrLayershell.namespace: "haze-corner"
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.NoButton
                        onEntered: dwell.restart()
                        onExited: dwell.stop()
                    }
                    Timer { id: dwell; interval: SettingsManager.corners.delayMs; onTriggered: Ui.run(c.action) }
                }
            }
        }
    }
}
