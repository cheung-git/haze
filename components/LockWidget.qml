import QtQuick
import qs.services
import qs.settings

// A gadget placed on the lock screen at the same spot as on the desktop (not draggable).
Item {
    id: w
    required property string wid
    readonly property var cfg: SettingsManager.widgetCfg(wid)
    property bool lockMode: true            // Gadgets look for this to drop their blur
    default property alias content: holder.data

    implicitWidth: holder.childrenRect.width
    implicitHeight: holder.childrenRect.height
    width: implicitWidth
    height: implicitHeight
    scale: cfg.s || 1
    transformOrigin: Item.Center
    x: Math.max(0, Math.min(parent.width - width, (cfg.lx != null ? cfg.lx : cfg.x) * parent.width - width / 2))
    y: Math.max(0, Math.min(parent.height - height, (cfg.ly != null ? cfg.ly : cfg.y) * parent.height - height / 2))
    Item { id: holder }
}
