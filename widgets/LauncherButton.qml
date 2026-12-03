import QtQuick
import qs.components
import qs.services

// Bar module: opens the launcher.
Item {
    readonly property bool wanted: true
    readonly property bool clickable: true
    implicitWidth: ic.implicitWidth
    implicitHeight: ic.implicitHeight
    Icon { id: ic; glyph: ""; size: 15; color: Theme.accent }
    function activate() { Ui.toggle("launcher") }
}
