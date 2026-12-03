import QtQuick
import qs.services

// Glyph from the Nerd Font symbols font (see README for the install step).
//   Icon { glyph: ""; size: 16 }
Text {
    property string glyph: ""
    property int size: Theme.fontSize + 3
    text: glyph
    color: Theme.text
    font.family: Theme.iconFont
    font.pixelSize: size
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
    Behavior on color { enabled: !Dbg.has("text"); ColorAnimation { duration: Theme.fast } }
}
