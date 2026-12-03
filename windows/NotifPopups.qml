import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.components
import qs.services
import qs.settings

// Toasts: new notifications slide in under the bar (top-right of the focused screen).
Scope {
  Variants {
    model: Quickshell.screens
    delegate: PanelWindow {
        id: w
        required property var modelData
        screen: modelData
        readonly property bool here: Ui.screenName === "" ? modelData === Quickshell.screens[0] : modelData.name === Ui.screenName
        visible: here && Notifs.popups.length > 0
        color: "transparent"
        anchors { top: true; right: true }
        margins { top: SettingsManager.bar.height + SettingsManager.bar.margin * 2 + 8; right: 16 }
        implicitWidth: 380
        implicitHeight: Math.max(1, col.implicitHeight)
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "haze-notify"
        mask: Region { item: col }

        Column {
            id: col
            width: 380
            property var hazeCtx: ({ x: (w.screen ? w.screen.width : 1920) - 16 - 380, y: w.margins.top,
                                     w: w.screen ? w.screen.width : 1920, h: w.screen ? w.screen.height : 1080 })
            spacing: 10
            Repeater {
                model: Notifs.popups
                delegate: NotifCard { required property var modelData; notif: modelData; toast: true; width: col.width; height: implicitHeight }
            }
        }
    }
}
}
