import QtQuick
import qs.services

// Slider with a glowing handle.
//   HSlider { from: 0; to: 1; value: X; onMoved: v => X = v }
Item {
    id: s
    property real from: 0
    property real to: 1
    property real value: 0
    property real stepSize: 0
    signal moved(real v)

    implicitWidth: 240
    implicitHeight: 22

    readonly property real ratio: to === from ? 0 : Math.max(0, Math.min(1, (value - from) / (to - from)))

    Rectangle {
        id: track
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width; height: 6; radius: 3
        color: Theme.surfaceTop
        Rectangle {
            width: handle.x + handle.width / 2
            height: parent.height; radius: 3
            color: Theme.accent
        }
    }
    Rectangle {
        id: handle
        width: 16; height: 16; radius: 8
        anchors.verticalCenter: parent.verticalCenter
        x: s.ratio * (s.width - width)
        color: Theme.accent
        scale: ma.pressed ? 1.25 : (ma.containsMouse ? 1.12 : 1)
        Behavior on scale { NumberAnimation { duration: Theme.fast; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.flowIn } }
        Behavior on x { enabled: !ma.pressed; NumberAnimation { duration: Theme.fast; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve } }
        Rectangle {                                    // soft halo
            anchors.centerIn: parent
            width: parent.width + 10; height: width; radius: width / 2
            color: Theme.accent
            opacity: ma.pressed ? 0.25 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.fast } }
        }
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        function update(mx) {
            const r = Math.max(0, Math.min(1, (mx - 8) / (s.width - 16)))
            let v = s.from + r * (s.to - s.from)
            if (s.stepSize > 0) v = Math.round(v / s.stepSize) * s.stepSize
            s.moved(v)
        }
        onPressed: mouse => update(mouse.x)
        onPositionChanged: mouse => { if (pressed) update(mouse.x) }
    }
}
