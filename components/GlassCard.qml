import QtQuick
import qs.services
import qs.settings

// Frosted, rounded card: blurred wallpaper slice + palette tint + optional border.
// Put content inside it; it sizes from implicitWidth/implicitHeight.
Item {
    id: c
    property real radius: 28
    property bool glass: true
    property bool bg: true                      // false = no pill, content floats on the wallpaper
    property color tint: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, Math.max(0.4, SettingsManager.appearance.widgetOpacity))
    default property alias content: holder.data

    FrostedGlass { anchors.fill: parent; visible: c.bg && active; allow: c.glass && c.bg; rTL: c.radius; rTR: c.radius; rBL: c.radius; rBR: c.radius }
    Rectangle {
        anchors.fill: parent
        visible: c.bg
        radius: c.radius
        color: c.tint
        border.width: Theme.borderPx
        border.color: Theme.border
    }
    Item { id: holder; anchors.fill: parent }
}
