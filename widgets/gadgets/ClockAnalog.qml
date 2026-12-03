import QtQuick
import Quickshell
import qs.components
import qs.services

Gadget {
    id: g
    implicitWidth: 190; implicitHeight: 190
    radius: 95
    SystemClock { id: clk; precision: SystemClock.Seconds }
    readonly property real hh: clk.date.getHours() % 12 + clk.date.getMinutes() / 60
    Item {
        anchors.centerIn: parent; width: 0; height: 0
        Repeater {
            model: 60
            delegate: Item {
                required property int index
                rotation: index * 6
                Rectangle { width: index % 5 === 0 ? 2.5 : 1; height: index % 5 === 0 ? 10 : 5; x: -width / 2; y: -82
                            color: index % 5 === 0 ? Theme.text : Theme.textDim; radius: 1 }
            }
        }
        Item { rotation: g.hh * 30
            Rectangle { width: 5; height: 46; x: -2.5; y: -46; radius: 2.5; color: Theme.text } }
        Item { rotation: clk.date.getMinutes() * 6 + clk.date.getSeconds() * 0.1
            Rectangle { width: 3.5; height: 68; x: -1.75; y: -68; radius: 2; color: Theme.text } }
        Item { rotation: clk.date.getSeconds() * 6
            Rectangle { width: 1.5; height: 74; x: -0.75; y: -74; color: Theme.accent } }
        Rectangle { width: 10; height: 10; radius: 5; x: -5; y: -5; color: Theme.accent }
    }
}
