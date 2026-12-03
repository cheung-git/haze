import QtQuick
import qs.components
import qs.services

// Bar module: now playing + transport controls.
Item {
    id: m
    readonly property bool wanted: Media.available
    readonly property bool clickable: false
    implicitWidth: row.implicitWidth
    implicitHeight: 24

    Row {
        id: row
        anchors.verticalCenter: parent.verticalCenter
        spacing: 10

        Icon { glyph: ""; size: 13; color: Theme.accent2; anchors.verticalCenter: parent.verticalCenter }

        Item {
            width: Math.min(200, label.implicitWidth)
            height: 24
            clip: true
            QtObject { id: sc; property real offset: 0 }
            HText {
                id: label
                anchors.verticalCenter: parent.verticalCenter
                text: Media.title + (Media.artist ? "  ·  " + Media.artist : "")
                font.pixelSize: Theme.small + 1
                // marquee when the text is wider than the 200px slot
                x: label.implicitWidth > 200 ? -sc.offset : 0
            }
            NumberAnimation {
                target: sc; property: "offset"
                from: 0; to: Math.max(1, label.implicitWidth - 176)
                duration: Math.max(1, to) * 40
                loops: Animation.Infinite
                running: label.implicitWidth > 200 && Media.playing
                onRunningChanged: if (!running) sc.offset = 0
            }
        }

        Repeater {
            model: 3
            delegate: Item {
                id: btn
                required property int index
                readonly property string glyph: index === 0 ? "\uf048" : index === 1 ? (Media.playing ? "\uf04c" : "\uf04b") : "\uf051"
                width: 26; height: 26
                Icon {
                    anchors.centerIn: parent
                    glyph: btn.glyph; size: 12
                    color: ma.containsMouse ? Theme.accent : Theme.text
                    scale: ma.pressed ? 0.8 : (ma.containsMouse ? 1.2 : 1)
                    Behavior on scale { NumberAnimation { duration: Theme.fast; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.flowIn } }
                }
                MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: { if (btn.index === 0) Media.prev(); else if (btn.index === 1) Media.toggle(); else Media.next() } }
            }
        }
    }
}
