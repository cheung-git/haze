import QtQuick
import qs.components
import qs.services

// Keep awake: no idle lock, no auto-sleep, no Haze sleep timer while on.
Gadget {
    id: g
    implicitWidth: 200; implicitHeight: 196
    readonly property int dur: cfg.dur !== undefined ? cfg.dur : 0       // minutes, 0 = until off
    function mmss(s) { s = Math.ceil(s); return pad(Math.floor(s / 3600)) + ":" + pad(Math.floor(s / 60) % 60) + ":" + pad(s % 60) }
    Column {
        anchors.centerIn: parent
        spacing: 10
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 76; height: 76; radius: 38
            color: Awake.on ? Theme.accent : Theme.surfaceTop
            border.width: 1; border.color: Awake.on ? Theme.accent : Theme.border
            Behavior on color { ColorAnimation { duration: Theme.normal } }
            scale: ma.pressed ? 0.94 : 1
            Behavior on scale { NumberAnimation { duration: Theme.fast } }
            Icon { anchors.centerIn: parent; glyph: ""; size: 28; color: Awake.on ? Theme.accentText : Theme.textDim }
            MouseArea { id: ma; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Awake.toggle(g.dur) }
        }
        HText { anchors.horizontalCenter: parent.horizontalCenter; font.weight: Font.DemiBold
                text: Awake.on ? (Awake.endAt > 0 ? "Awake " + g.mmss(Awake.remaining) : "Staying awake") : "Normal sleep" }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter; spacing: 6
            Repeater { model: [0, 30, 60, 120]
                delegate: HButton { required property int modelData; minHeight: 26; padding: 9
                                    text: modelData === 0 ? "∞" : (modelData >= 60 ? modelData / 60 + "h" : modelData + "m")
                                    selected: g.dur === modelData
                                    onClicked: { g.save({ dur: modelData }); if (Awake.on) Awake.start(modelData) } } }
        }
    }
}
