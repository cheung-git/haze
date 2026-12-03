import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import qs.components
import qs.services
import qs.settings

// Bar module: tray icons, volume, battery, power button.
Item {
    readonly property bool wanted: true
    readonly property bool clickable: false
    implicitWidth: row.implicitWidth
    implicitHeight: 22

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 12

        // system tray
        Repeater {
            model: SettingsManager.bar.tray ? SystemTray.items : []
            delegate: Item {
                id: tray
                required property var modelData
                // icons arrive as theme names, file paths or image:// URLs (NordVPN uses the latter)
                readonly property string src: {
                    const i = "" + modelData.icon
                    if (i === "") return ""
                    if (i.indexOf("image://icon/") === 0) return Quickshell.iconPath(i.substring(13), true)
                    if (i.indexOf("://") > 0 || i.charAt(0) === "/") return i
                    return Quickshell.iconPath(i, true)
                }
                visible: src !== ""
                width: visible ? 18 : 0; height: 18
                anchors.verticalCenter: parent.verticalCenter
                Image {
                    anchors.fill: parent
                    source: tray.src
                    sourceSize: Qt.size(36, 36)
                    smooth: true
                    scale: tma.containsMouse ? 1.15 : 1
                    Behavior on scale { NumberAnimation { duration: Theme.fast; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.flowIn } }
                }
                MouseArea {
                    id: tma
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: m => m.button === Qt.RightButton ? tray.modelData.secondaryActivate()
                                                                : tray.modelData.activate()
                }
            }
        }

        // notifications: click = open the stack, right-click = quiet mode
        Item {
            width: 22; height: 22
            anchors.verticalCenter: parent.verticalCenter
            Icon { anchors.centerIn: parent; glyph: SettingsManager.notify.dnd ? "\uf1f6" : "\uf0f3"; size: 14
                   color: Notifs.count > 0 ? Theme.accent : Theme.text }
            Rectangle { visible: Notifs.count > 0; width: 8; height: 8; radius: 4; color: Theme.accent
                        anchors.right: parent.right; anchors.top: parent.top; anchors.topMargin: 1 }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: m => m.button === Qt.RightButton ? SettingsManager.notify.dnd = !SettingsManager.notify.dnd
                                                            : Ui.toggle("notifications")
            }
        }

        // volume (scroll to change, click to mute)
        Item {
            width: vrow.implicitWidth; height: 22
            Row {
                id: vrow
                spacing: 6
                anchors.verticalCenter: parent.verticalCenter
                Icon { glyph: SystemStats.muted ? "" : SystemStats.volume < 0.35 ? "" : ""
                       size: 14; color: SystemStats.muted ? Theme.danger : Theme.text }
                HText { text: Math.round(SystemStats.volume * 100) + "%"; font.pixelSize: Theme.small + 1; dim: true }
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: SystemStats.toggleMute()
                onWheel: w => SystemStats.setVolume(SystemStats.volume + (w.angleDelta.y > 0 ? 0.05 : -0.05))
            }
        }

        // battery
        Row {
            visible: SystemStats.hasBattery
            spacing: 6
            anchors.verticalCenter: parent.verticalCenter
            Icon {
                glyph: SystemStats.charging ? ""
                     : SystemStats.batteryLevel > 0.85 ? "" : SystemStats.batteryLevel > 0.6 ? ""
                     : SystemStats.batteryLevel > 0.35 ? "" : SystemStats.batteryLevel > 0.12 ? "" : ""
                size: 14
                color: SystemStats.batteryLevel < 0.15 && !SystemStats.charging ? Theme.danger : Theme.text
            }
            HText { text: Math.round(SystemStats.batteryLevel * 100) + "%"; font.pixelSize: Theme.small + 1; dim: true }
        }

        // settings (gear)
        Item {
            width: 22; height: 22
            Icon {
                id: gear
                anchors.centerIn: parent
                glyph: "\uf013"; size: 15
                color: gma.containsMouse ? Theme.accent : Theme.textDim
                rotation: gma.containsMouse ? 90 : 0
                Behavior on rotation { NumberAnimation { duration: Theme.normal; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve } }
            }
            MouseArea { id: gma; anchors.fill: parent; hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor; onClicked: { Ui.originFrom(gma.parent); Ui.toggle("settings") } }
        }

        // power
        Item {
            width: 22; height: 22
            Icon {
                anchors.centerIn: parent
                glyph: ""; size: 14
                color: pma.containsMouse ? Theme.danger : Theme.textDim
                scale: pma.containsMouse ? 1.15 : 1
                Behavior on scale { NumberAnimation { duration: Theme.fast; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.flowIn } }
            }
            MouseArea { id: pma; anchors.fill: parent; hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor; onClicked: { Ui.originFrom(pma.parent); Ui.toggle("power") } }
        }
    }
}
