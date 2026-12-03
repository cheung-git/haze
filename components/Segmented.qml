import QtQuick
import qs.services

// Segmented picker with a sliding highlight.
//   Segmented { options: [{label:"Island",value:"island"}, ...]; current: X; onPicked: v => X = v }
// `options` may also be a plain array of strings.
Item {
    id: seg
    property var options: []
    property var current: ""
    signal picked(var value)

    implicitHeight: 30
    implicitWidth: row.implicitWidth + 8

    function _val(o) { return typeof o === "string" ? o : o.value }
    function _lab(o) { return typeof o === "string" ? o : o.label }
    readonly property int idx: {
        for (let i = 0; i < options.length; i++) if (_val(options[i]) === current) return i
        return -1
    }

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: Theme.surfaceTop
        opacity: 0.6
    }
    // sliding highlight
    Rectangle {
        id: hl
        readonly property var item: seg.idx >= 0 ? rep.itemAt(seg.idx) : null
        visible: item !== null
        x: item ? item.x + row.x : 0
        y: 4
        width: item ? item.width : 0
        height: seg.height - 8
        radius: height / 2
        color: Theme.accent
        Behavior on x { NumberAnimation { duration: Theme.normal; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve } }
        Behavior on width { NumberAnimation { duration: Theme.normal; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve } }
    }
    Row {
        id: row
        x: 4
        height: parent.height
        Repeater {
            id: rep
            model: seg.options
            delegate: Item {
                required property var modelData
                required property int index
                width: lab.implicitWidth + 24
                height: seg.height
                HText {
                    id: lab
                    anchors.centerIn: parent
                    text: seg._lab(modelData)
                    font.pixelSize: Theme.small + 1
                    color: seg.idx === index ? Theme.accentText : Theme.textDim
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: seg.picked(seg._val(modelData))
                }
            }
        }
    }
}
