import QtQuick
import qs.components
import qs.services

Gadget {
    id: g
    implicitWidth: 260; implicitHeight: col.implicitHeight + 36
    Column {
        id: col
        anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
        anchors.margins: 18; anchors.topMargin: 18
        spacing: 8
        HText { text: "To-do"; color: Theme.accent; font.weight: Font.DemiBold }
        Repeater {
            model: Store.tasks.filter(t => !t.done).slice(0, 6)
            delegate: Row {
                id: tr
                required property var modelData
                spacing: 10
                Rectangle { width: 16; height: 16; radius: 8; color: "transparent"; border.width: 2; border.color: Theme.textDim
                            anchors.verticalCenter: parent.verticalCenter
                            MouseArea { anchors.fill: parent; anchors.margins: -5; cursorShape: Qt.PointingHandCursor; onClicked: Store.toggleTask(tr.modelData.id) } }
                HText { text: tr.modelData.title; width: 200; elide: Text.ElideRight }
            }
        }
        HText { visible: Store.tasks.filter(t => !t.done).length === 0; text: "All done"; dim: true }
    }
}
