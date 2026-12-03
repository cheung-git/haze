import QtQuick
import qs.services

// Rounded single-line text field.
Rectangle {
    id: f
    property alias text: input.text
    property string placeholder: ""
    property alias input: input
    property bool password: false
    property string icon: ""
    signal accepted(string text)
    signal edited(string text)
    signal tabPressed()
    signal backtabPressed()
    signal upPressed()
    signal downPressed()

    implicitWidth: 220
    implicitHeight: 36
    radius: Theme.radius(height)
    color: Theme.surfaceTop
    opacity: 0.95
    border.width: 1
    border.color: input.activeFocus ? Theme.accent : Theme.border
    Behavior on border.color { ColorAnimation { duration: Theme.fast } }

    Icon {
        id: ic
        visible: f.icon !== ""
        glyph: f.icon; size: 14
        color: Theme.textDim
        anchors.left: parent.left; anchors.leftMargin: 12
        anchors.verticalCenter: parent.verticalCenter
    }
    TextInput {
        id: input
        anchors.fill: parent
        anchors.leftMargin: ic.visible ? 34 : 14
        anchors.rightMargin: 14
        verticalAlignment: TextInput.AlignVCenter
        color: Theme.text
        selectionColor: Theme.accent
        selectedTextColor: Theme.accentText
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
        echoMode: f.password ? TextInput.Password : TextInput.Normal
        clip: true
        onAccepted: f.accepted(text)
        onTextEdited: f.edited(text)
        Keys.onTabPressed: f.tabPressed()
        Keys.onBacktabPressed: f.backtabPressed()
        Keys.onUpPressed: f.upPressed()
        Keys.onDownPressed: f.downPressed()
        HText {
            visible: input.text === "" && !input.preeditText
            text: f.placeholder
            dim: true
            anchors.verticalCenter: parent.verticalCenter
        }
    }
}
