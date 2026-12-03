import QtQuick
import qs.components
import qs.services
import qs.settings

// Widget tray: a folder for the widgets you use less. Tap to open; in edit mode drag a widget onto it.
Gadget {
    id: g
    implicitWidth: 150; implicitHeight: 160
    readonly property var members: preview ? [] : SettingsManager.trayMembers(wid)
    readonly property var sample: ["clock-digital", "weather", "timer", "nowplaying"]
    readonly property bool hot: !preview && Ui.dropTray === wid
    scale: hot ? 1.08 : 1
    Behavior on scale { NumberAnimation { duration: Theme.fast; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.flowIn } }

    Column {
        anchors.centerIn: parent
        spacing: 10
        Grid {
            anchors.horizontalCenter: parent.horizontalCenter
            columns: 2; spacing: 8
            Repeater {
                model: 4
                delegate: Rectangle {
                    id: cell
                    required property int index
                    readonly property string type: g.preview ? g.sample[index] : (index < g.members.length ? (SettingsManager.widgetCfg(g.members[index]).type || "") : "")
                    width: 48; height: 48; radius: 14
                    color: type !== "" ? Theme.accentSoft : Theme.alpha(Theme.text, 0.06)
                    Icon { anchors.centerIn: parent; visible: cell.type !== ""
                           glyph: cell.type !== "" && Gadgets.find(cell.type) ? Gadgets.find(cell.type).icon : ""
                           size: 20; color: Theme.accentSoftText }
                }
            }
        }
        HText { anchors.horizontalCenter: parent.horizontalCenter; font.weight: Font.DemiBold
                text: "Tray" + (g.members.length > 0 ? "  ·  " + g.members.length : "") }
    }
    MouseArea {
        anchors.fill: parent; enabled: !g.preview && !Ui.editMode; cursorShape: Qt.PointingHandCursor
        onClicked: Ui.openTray = g.wid
    }
}
