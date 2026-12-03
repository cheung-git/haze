import QtQuick
import Quickshell
import qs.components
import qs.services

Gadget {
    id: g
    implicitWidth: 260; implicitHeight: 262
    SystemClock { id: clk; precision: SystemClock.Minutes }
    readonly property date first: new Date(clk.date.getFullYear(), clk.date.getMonth(), 1)
    Column {
        anchors.centerIn: parent
        spacing: 6
        HText { text: Qt.formatDate(clk.date, "MMMM yyyy"); font.weight: Font.DemiBold; color: Theme.accent }
        Grid {
            columns: 7
            Repeater { model: ["M","T","W","T","F","S","S"]
                delegate: HText { required property string modelData; width: 32; horizontalAlignment: Text.AlignHCenter
                                  text: modelData; dim: true; font.pixelSize: Theme.small - 1 } }
            Repeater {
                model: 42
                delegate: Item {
                    required property int index
                    readonly property date d: new Date(g.first.getFullYear(), g.first.getMonth(), 1 - (g.first.getDay() + 6) % 7 + index)
                    readonly property bool today: d.toDateString() === clk.date.toDateString()
                    width: 32; height: 28
                    Rectangle { anchors.centerIn: parent; width: 26; height: 26; radius: 13; color: Theme.accent; visible: parent.today }
                    HText { anchors.centerIn: parent; text: parent.d.getDate(); font.pixelSize: Theme.small
                            color: parent.today ? Theme.accentText : (parent.d.getMonth() === g.first.getMonth() ? Theme.text : Theme.alpha(Theme.textDim, 0.45)) }
                }
            }
        }
    }
}
