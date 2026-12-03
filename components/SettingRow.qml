import QtQuick
import QtQuick.Layouts
import qs.services

// One line in the Settings app: label + optional description on the left, control on the right.
//   SettingRow { label: "Blur"; description: "..."; Toggle { ... } }
Item {
    id: r
    property string label: ""
    property string description: ""
    property string valueText: ""                    // shown left of the control (e.g. "35 %")
    default property alias control: slot.data

    readonly property bool match: (label + " " + description).toLowerCase().indexOf(Ui.settingsQuery) >= 0
    visible: Ui.settingsQuery === "" || match

    Layout.fillWidth: true
    implicitHeight: Math.max(40, col.implicitHeight + 12)

    RowLayout {
        anchors.fill: parent
        spacing: 16
        ColumnLayout {
            id: col
            Layout.fillWidth: true
            spacing: 2
            HText { text: r.label; Layout.fillWidth: true; elide: Text.ElideRight }
            HText {
                visible: r.description !== ""
                text: r.description
                dim: true
                font.pixelSize: Theme.small
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
        }
        HText {
            visible: r.valueText !== ""
            text: r.valueText
            dim: true
            mono: true
            font.pixelSize: Theme.small
            Layout.alignment: Qt.AlignVCenter
        }
        Row {
            id: slot
            spacing: 8
            Layout.alignment: Qt.AlignVCenter
        }
    }
}
