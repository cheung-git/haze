import QtQuick
import QtQuick.Layouts
import qs.services

// A titled rounded card that holds SettingRows.
ColumnLayout {
    id: g
    property string title: ""
    default property alias rows: card.data
    Layout.fillWidth: true
    spacing: 8

    // when searching, a group shows only if one of its rows matches
    property bool hit: true
    visible: Ui.settingsQuery === "" || hit
    function recheck() {
        const q = Ui.settingsQuery
        let h = false
        for (let i = 0; i < card.children.length; i++) if (card.children[i].match === true) { h = true; break }
        hit = h
    }
    Component.onCompleted: recheck()
    Connections { target: Ui; function onSettingsQueryChanged() { g.recheck() } }

    HText {
        visible: g.title !== ""
        text: g.title.toUpperCase()
        dim: true
        font.pixelSize: Theme.small - 1
        font.letterSpacing: 1.8
        font.weight: Font.DemiBold
        leftPadding: 6
    }
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: card.implicitHeight + 20
        radius: 20
        color: Theme.alpha(Theme.surfaceTop, 0.45)
        border.width: Theme.borderPx
        border.color: Theme.border
        ColumnLayout {
            id: card
            anchors.fill: parent
            anchors.margins: 10
            anchors.leftMargin: 16
            anchors.rightMargin: 16
            spacing: 2
        }
    }
}
