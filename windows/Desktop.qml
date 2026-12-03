import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.components
import qs.services
import qs.settings
import qs.widgets

// The desktop layer (one per screen, below every window):
//   wallpaper (cross-fades) -> dim -> draggable widgets
// Everything here is switchable from Settings > Desktop.
PanelWindow {
    id: win
    required property var modelData
    screen: modelData

    color: Theme.surface
    visible: !Ui.gaming
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "haze-desktop"

    readonly property var pD: SettingsManager.desktop
    readonly property var pA: SettingsManager.appearance

    Item {
        id: root
        anchors.fill: parent

        // ---------------- wallpaper (two images, cross-faded) ----------------
        property bool aFront: true
        readonly property string wanted: pD.showWallpaper && SettingsManager.general.wallpaper !== ""
                                         ? "file://" + SettingsManager.general.wallpaper : ""
        onWantedChanged: { if (aFront) imgB.source = wanted; else imgA.source = wanted }
        Component.onCompleted: imgA.source = wanted

        component Wall: Image {
            anchors.fill: parent
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            smooth: true
            sourceSize.width: width
            sourceSize.height: height
            Behavior on opacity { NumberAnimation { duration: Theme.slow; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve } }
        }
        Wall { id: imgA; opacity: root.wanted === "" ? 0 : (root.aFront ? 1 : 0)
               onStatusChanged: if (status === Image.Ready && !root.aFront) root.aFront = true }
        Wall { id: imgB; opacity: root.wanted === "" ? 0 : (root.aFront ? 0 : 1)
               onStatusChanged: if (status === Image.Ready && root.aFront && source.toString() !== "") root.aFront = false }

        // no wallpaper: a quiet palette-driven glow
        Rectangle {
            anchors.fill: parent
            visible: root.wanted === ""
            gradient: Gradient {
                GradientStop { position: 0; color: Theme.surface }
                GradientStop { position: 0.55; color: Theme.surfaceHi }
                GradientStop { position: 1; color: Theme.surface }
            }
        }

        // dim the whole picture
        Rectangle {
            anchors.fill: parent
            color: "black"
            opacity: pA.dimMode === "whole" ? pA.dim : 0
            Behavior on opacity { NumberAnimation { duration: Theme.normal } }
        }


        // ---------------- widgets ----------------

        // user-added gadgets (clocks, timers, weather...)
        Repeater {
            model: SettingsManager.desktopIds
            delegate: DesktopWidget {
                id: dw
                required property string modelData
                required property int index
                wid: modelData
                Timer { id: settleT; interval: 500 + dw.index * 150; onTriggered: dw.settle() }
                Loader {
                    source: Qt.resolvedUrl("../widgets/gadgets/" + Gadgets.file(dw.cfg.type))
                    onLoaded: { item.wid = dw.wid; settleT.start() }
                }
            }
        }

        TrayPanel { anchors.fill: parent }

        // edit-mode hint
        PillWidget {
            visible: opacity > 0
            opacity: Ui.editMode ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.normal } }
            interactive: true
            family: "popup"
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom; anchors.bottomMargin: 40
            onClicked: Ui.editMode = false
            Icon { glyph: ""; size: 14; color: Theme.accent }
            HText { text: "Drag to move · scroll to resize · click here when done" }
            HButton { text: "Add widget"; icon: "\uf067"; minHeight: 28
                      onClicked: { Ui.editMode = false; Ui.settingsPageReq = 3; Ui.open("settings") } }
        }

        property var hazeCtx: ({ x: 0, y: 0, w: win.width, h: win.height })
    }
}
