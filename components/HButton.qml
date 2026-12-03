import QtQuick
import qs.services

// Small text/icon button used inside popups and the Settings app.
PillWidget {
    id: btn
    property string text: ""
    property string icon: ""
    property bool primary: false

    family: "widget"
    glass: false
    interactive: true
    minHeight: 30
    padding: 14
    vPadding: 0
    accented: primary

    Icon { visible: btn.icon !== ""; glyph: btn.icon; size: 14
           color: btn.primary ? Theme.accentText : Theme.text }
    HText {
        visible: btn.text !== ""
        text: btn.text
        color: btn.primary ? Theme.accentText : (btn.selected ? Theme.accentSoftText : Theme.text)
    }
}
