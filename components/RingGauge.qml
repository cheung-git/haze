import QtQuick
import qs.services

// Circular gauge with a centre value and a caption underneath.
//   RingGauge { value: 0.6; text: "60%"; caption: "RAIN" }
Item {
    id: g
    property real value: 0                 // 0..1
    property string text: ""
    property string caption: ""
    property int size: 52
    property color color: Theme.accent
    property real _shown: 0

    implicitWidth: size
    implicitHeight: size + 18

    onValueChanged: _shown = Math.max(0, Math.min(1, value))
    Component.onCompleted: _shown = Math.max(0, Math.min(1, value))
    Behavior on _shown { NumberAnimation { duration: Theme.slow; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve } }
    on_ShownChanged: canvas.requestPaint()
    onColorChanged: canvas.requestPaint()

    Canvas {
        id: canvas
        width: g.size; height: g.size
        antialiasing: true
        onPaint: {
            const ctx = getContext("2d")
            ctx.reset()
            const c = width / 2, r = c - 4
            ctx.lineWidth = 3
            ctx.lineCap = "round"
            ctx.strokeStyle = Qt.rgba(g.color.r, g.color.g, g.color.b, 0.18)
            ctx.beginPath(); ctx.arc(c, c, r, 0, Math.PI * 2); ctx.stroke()
            ctx.strokeStyle = g.color
            ctx.beginPath()
            ctx.arc(c, c, r, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * Math.max(0.001, g._shown))
            ctx.stroke()
        }
    }
    HText { anchors.centerIn: canvas; text: g.text; font.pixelSize: Theme.small; mono: true }
    HText {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: canvas.bottom; anchors.topMargin: 2
        text: g.caption; dim: true
        font.pixelSize: Theme.small - 2; font.letterSpacing: 1.2
    }
}
