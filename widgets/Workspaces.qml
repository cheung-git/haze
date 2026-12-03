import QtQuick
import qs.components
import qs.services

// Bar module: workspace dots. The active one stretches into an accent pill showing its number.
Item {
    readonly property bool wanted: true
    readonly property bool clickable: false
    implicitWidth: row.implicitWidth
    implicitHeight: 22

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 6
        Repeater {
            model: Compositor.workspaces
            delegate: Rectangle {
                id: dot
                required property var modelData
                readonly property bool active: modelData.active
                width: active ? 30 : 10
                height: active ? 22 : 10
                radius: height / 2
                anchors.verticalCenter: parent.verticalCenter
                color: active ? Theme.accent
                     : modelData.urgent ? Theme.danger
                     : modelData.occupied ? Theme.accent2 : Theme.alpha(Theme.textDim, 0.35)
                Behavior on width  { NumberAnimation { duration: Theme.normal; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.flowIn } }
                Behavior on height { NumberAnimation { duration: Theme.normal; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.flowIn } }
                Behavior on color  { ColorAnimation { duration: Theme.normal } }
                scale: ma.containsMouse && !active ? 1.5 : 1
                Behavior on scale { NumberAnimation { duration: Theme.fast; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.flowIn } }

                HText {
                    anchors.centerIn: parent
                    text: dot.modelData.id
                    opacity: dot.active ? 1 : 0
                    color: Theme.accentText
                    font.pixelSize: Theme.small
                    font.bold: true
                    Behavior on opacity { NumberAnimation { duration: Theme.fast } }
                }
                MouseArea {
                    id: ma
                    anchors.fill: parent
                    anchors.margins: -4
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Compositor.go(dot.modelData.id)
                }
            }
        }
    }
    WheelHandler {
        onWheel: e => Compositor.go(Math.max(1, Compositor.activeId + (e.angleDelta.y > 0 ? -1 : 1)))
    }
}
