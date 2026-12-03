import QtQuick
import qs.components
import qs.services

Gadget {
    id: g
    implicitWidth: 300; implicitHeight: 110
    Row {
        anchors.verticalCenter: parent.verticalCenter
        anchors.left: parent.left; anchors.leftMargin: 16
        spacing: 14
        Rectangle {
            width: 78; height: 78; radius: 16; color: Theme.accentSoft; clip: true
            Image { anchors.fill: parent; source: Media.art; visible: Media.art !== ""; fillMode: Image.PreserveAspectCrop; asynchronous: true }
            Icon { anchors.centerIn: parent; glyph: ""; size: 24; color: Theme.accent; visible: Media.art === "" }
        }
        Column {
            width: 170; anchors.verticalCenter: parent.verticalCenter; spacing: 4
            HText { text: Media.available && Media.title !== "" ? Media.title : "Nothing playing"; width: parent.width; elide: Text.ElideRight; font.weight: Font.DemiBold }
            HText { text: Media.artist; dim: true; width: parent.width; elide: Text.ElideRight; font.pixelSize: Theme.small; visible: text !== "" }
            Row {
                spacing: 18
                Repeater {
                    model: [{ g: "", f: "prev" }, { g: Media.playing ? "" : "", f: "toggle" }, { g: "", f: "next" }]
                    delegate: Icon { required property var modelData; glyph: modelData.g; size: 15; color: Theme.text
                        MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: Media[parent.modelData.f]() } }
                }
            }
        }
    }
}
