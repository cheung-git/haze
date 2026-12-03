import QtQuick
import QtQuick.Window
import qs.components
import qs.services
import qs.settings

// Audio visualizer (Cava). By default: no pill, spanning the whole bottom of the screen.
// Options (Settings > Widgets): pill background on/off, full width / compact.
Gadget {
    id: v
    readonly property bool full: cfg.full !== false
    readonly property bool wide: full && !preview
    bg: cfg.pill === true
    implicitWidth: wide ? Math.max(300, Window.width - 48) : 260
    implicitHeight: wide ? 96 : 120

    Column {
        anchors.centerIn: parent
        spacing: 6
        CavaVisualizer {
            width: v.implicitWidth - (v.bg ? 44 : 0)
            height: v.wide ? 72 : 56
            bars: v.wide ? Math.min(160, Math.max(24, Math.round(width / 11))) : SettingsManager.cava.bars
            active: SettingsManager.cava.enabled && v.visible && !v.preview
        }
        HText { visible: Media.available && !v.wide; width: 220; elide: Text.ElideRight; horizontalAlignment: Text.AlignHCenter; dim: true; font.pixelSize: Theme.small - 1
                text: Media.title + (Media.artist ? "  ·  " + Media.artist : "") }
    }
}
