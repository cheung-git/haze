import QtQuick
import qs.services

// Themed text. Use `dim: true` for secondary copy, `mono: true` for numbers/clock.
Text {
    property bool dim: false
    property bool mono: false
    color: dim ? Theme.textDim : Theme.text
    font.family: mono ? Theme.mono : Theme.font
    font.pixelSize: Theme.fontSize
    verticalAlignment: Text.AlignVCenter
    Behavior on color { enabled: !Dbg.has("text"); ColorAnimation { duration: Theme.fast } }
}
