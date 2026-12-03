import QtQuick
import qs.services

// iOS-style switch.  Toggle { checked: X; onToggled: v => X = v }
Item {
    id: t
    property bool checked: false
    signal toggled(bool value)

    implicitWidth: 42
    implicitHeight: 24

    Rectangle {
        id: track
        anchors.fill: parent
        radius: height / 2
        color: t.checked ? Theme.accent : Theme.surfaceTop
        border.width: 1
        border.color: t.checked ? "transparent" : Theme.border
        Behavior on color { ColorAnimation { duration: Theme.fast } }
    }
    Rectangle {
        id: knob
        width: ma.pressed ? 22 : 18
        height: 18
        radius: 9
        anchors.verticalCenter: parent.verticalCenter
        x: t.checked ? t.width - width - 3 : 3
        color: t.checked ? Theme.accentText : Theme.textDim
        Behavior on x { NumberAnimation { duration: Theme.fast; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.flowIn } }
        Behavior on width { NumberAnimation { duration: 90 } }
        Behavior on color { ColorAnimation { duration: Theme.fast } }
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: t.toggled(!t.checked)
    }
}
