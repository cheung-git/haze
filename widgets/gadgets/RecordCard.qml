import QtQuick
import qs.components
import qs.services

// Screen recorder (wf-recorder) -> ~/Videos/Screen Recordings
Gadget {
    id: g
    implicitWidth: 210; implicitHeight: 210
    readonly property bool area: cfg.area === true
    readonly property bool audio: cfg.audio === true
    function mmss(s) { s = Math.floor(s); return pad(Math.floor(s / 60)) + ":" + pad(s % 60) }
    Column {
        anchors.centerIn: parent
        spacing: 10
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 76; height: 76; radius: 38
            color: Theme.surfaceTop
            border.width: 2; border.color: Recorder.recording ? Theme.danger : Theme.border
            scale: ma.pressed ? 0.94 : 1
            Behavior on scale { NumberAnimation { duration: Theme.fast } }
            Rectangle {                                   // red dot -> stop square
                anchors.centerIn: parent
                width: Recorder.recording ? 26 : 34; height: width
                radius: Recorder.recording ? 6 : width / 2
                color: Theme.danger
                Behavior on width { NumberAnimation { duration: Theme.normal; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve } }
                Behavior on radius { NumberAnimation { duration: Theme.normal } }
                SequentialAnimation on opacity { running: Recorder.recording; loops: Animation.Infinite
                    NumberAnimation { to: 0.45; duration: 700 } NumberAnimation { to: 1; duration: 700 } }
            }
            MouseArea { id: ma; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Recorder.toggle(g.area, g.audio) }
        }
        HText { anchors.horizontalCenter: parent.horizontalCenter; font.weight: Font.DemiBold; mono: true
                text: Recorder.recording ? g.mmss(Recorder.elapsed) : (Recorder.status !== "" ? Recorder.status : "Ready") }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter; spacing: 6
            visible: !Recorder.recording
            HButton { text: "Screen"; minHeight: 26; padding: 9; selected: !g.area; onClicked: g.save({ area: false }) }
            HButton { text: "Area";   minHeight: 26; padding: 9; selected: g.area;  onClicked: g.save({ area: true }) }
            HButton { text: "Audio";  minHeight: 26; padding: 9; selected: g.audio; onClicked: g.save({ audio: !g.audio }) }
        }
        HText { visible: Recorder.recording; anchors.horizontalCenter: parent.horizontalCenter; dim: true; font.pixelSize: Theme.small - 1
                text: "Saving to Screen Recordings" }
    }
}
