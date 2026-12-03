import QtQuick
import qs.services

// Small live thumbnail of a gadget (used in Settings > Widgets).
Item {
    id: p
    property string type: ""
    property var opts: ({})
    property real boxW: 176
    property real boxH: 112
    width: boxW; height: boxH
    clip: true
    Loader {
        id: ld
        anchors.centerIn: parent
        source: p.type === "" ? "" : Qt.resolvedUrl("../widgets/gadgets/" + Gadgets.file(p.type))
        scale: item && item.width > 0 && item.height > 0 ? Math.min(1, (p.boxW - 16) / item.width, (p.boxH - 16) / item.height) : 1
        onLoaded: item.previewCfg = Qt.binding(() => p.opts)
    }
    MouseArea { anchors.fill: parent }   // previews are look-only
}
