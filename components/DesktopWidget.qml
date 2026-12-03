import QtQuick
import qs.components
import qs.services
import qs.settings

// Wrapper for widgets that live on the desktop layer.
//   * Position + scale come from settings:  desktop.widgets.<wid> = { enabled, x, y, s }
//     (x / y are the widget's centre as a fraction of the screen, so layouts survive resolution
//     changes and multi-monitor setups).
//   * In edit mode (Ui.editMode, toggled from Settings or "> edit desktop") you can drag
//     widgets anywhere and use the mouse wheel to resize them. Changes are committed on release.
Item {
    id: w
    required property string wid
    readonly property var cfg: SettingsManager.desktop.widgets[wid] || ({ enabled: false, x: 0.5, y: 0.5, s: 1 })
    default property alias content: holder.data

    visible: cfg.enabled
    implicitWidth: holder.childrenRect.width
    implicitHeight: holder.childrenRect.height
    width: implicitWidth
    height: implicitHeight
    scale: cfg.s || 1
    transformOrigin: Item.Center

    // ---- no overlapping (like macOS): widgets keep a gap from each other ----
    function rectAt(px, py, sc) {
        const sw = width * sc, sh = height * sc
        return { x: px + (width - sw) / 2, y: py + (height - sh) / 2, w: sw, h: sh }
    }
    function overlaps(px, py, sc) {
        const a = rectAt(px, py, sc), gap = 14
        const sibs = parent.children
        for (let i = 0; i < sibs.length; i++) {
            const o = sibs[i]
            if (o === w || o.wid === undefined || o.wid === "" || !o.visible || o.width <= 0) continue
            const b = o.rectAt(o.dragging ? o.dragX : o.x, o.dragging ? o.dragY : o.y, o.scale || 1)
            if (o.cfg.type === "tray" && cfg.type !== "tray" && dragging && a.x + a.w / 2 > b.x && a.x + a.w / 2 < b.x + b.w && a.y + a.h / 2 > b.y && a.y + a.h / 2 < b.y + b.h) continue   // hovering over a tray
            if (a.x < b.x + b.w + gap && a.x + a.w + gap > b.x && a.y < b.y + b.h + gap && a.y + a.h + gap > b.y) return true
        }
        return false
    }
    // nearest free spot to (px, py)
    function findFree(px, py, sc) {
        if (!overlaps(px, py, sc)) return { x: px, y: py }
        let best = null, bd = 1e12
        for (let y = 70; y <= parent.height - height; y += 24)
            for (let x = 16; x <= parent.width - width; x += 24) {
                const d = (x - px) * (x - px) + (y - py) * (y - py)
                if (d < bd && !overlaps(x, y, sc)) { bd = d; best = { x: x, y: y } }
            }
        return best || { x: px, y: py }
    }
    // called once after load: nudge into free space and remember it
    function settle() {
        const p = findFree(x, y, scale)
        if (Math.abs(p.x - x) > 1 || Math.abs(p.y - y) > 1)
            SettingsManager.setWidgetCfg(wid, { x: (p.x + width / 2) / parent.width, y: (p.y + height / 2) / parent.height })
    }

    // the tray (if any) under the centre of the widget being dragged
    function trayUnder(px, py) {
        if (cfg.type === "tray") return ""
        const cx = px + width / 2, cy = py + height / 2, sibs = parent.children
        for (let i = 0; i < sibs.length; i++) {
            const o = sibs[i]
            if (o === w || o.wid === undefined || !o.visible || !o.cfg || o.cfg.type !== "tray") continue
            if (cx > o.x && cx < o.x + o.width && cy > o.y && cy < o.y + o.height) return o.wid
        }
        return ""
    }
    property bool dragging: false
    property real dragX: 0
    property real dragY: 0
    function clampX(v) { return Math.max(0, Math.min(parent.width - width, v)) }
    function clampY(v) { return Math.max(0, Math.min(parent.height - height, v)) }
    x: dragging ? dragX : clampX(cfg.x * parent.width - width / 2)
    y: dragging ? dragY : clampY(cfg.y * parent.height - height / 2)

    // optional soft dim behind the widget ("Dim it -> Behind widgets")
    Rectangle {
        anchors.fill: parent
        anchors.margins: -16
        radius: 22
        color: "black"
        opacity: SettingsManager.appearance.dimMode === "behind" ? SettingsManager.appearance.dim * 0.6 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.normal } }
    }

    Item { id: holder }

    // edit-mode chrome
    Rectangle {
        anchors.fill: parent
        anchors.margins: -10
        radius: 16
        color: Theme.alpha(Theme.accent, ma.containsMouse || w.dragging ? 0.14 : 0.06)
        border.width: 1.5
        border.color: Theme.accent
        opacity: Ui.editMode ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: Theme.fast } }
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        anchors.margins: -10
        enabled: Ui.editMode
        hoverEnabled: true
        cursorShape: w.dragging ? Qt.ClosedHandCursor : Qt.OpenHandCursor
        property real offX: 0
        property real offY: 0
        onPressed: m => {
            const p = mapToItem(w.parent, m.x, m.y)
            w.dragX = w.x; w.dragY = w.y
            offX = p.x - w.x; offY = p.y - w.y
            w.dragging = true
        }
        onPositionChanged: m => {
            if (!w.dragging) return
            const p = mapToItem(w.parent, m.x, m.y)
            const nx = w.clampX(p.x - offX), ny = w.clampY(p.y - offY), sc = w.cfg.s || 1
            if (!w.overlaps(nx, ny, sc)) { w.dragX = nx; w.dragY = ny }
            else if (!w.overlaps(nx, w.dragY, sc)) w.dragX = nx        // slide along edges
            else if (!w.overlaps(w.dragX, ny, sc)) w.dragY = ny
            Ui.dropTray = w.trayUnder(w.dragX, w.dragY)
        }
        onReleased: {
            if (!w.dragging) return
            const tid = w.trayUnder(w.dragX, w.dragY)
            Ui.dropTray = ""
            if (tid !== "") { w.dragging = false; SettingsManager.moveToTray(w.wid, tid); return }
            SettingsManager.setWidgetCfg(w.wid, { x: (w.dragX + w.width / 2) / w.parent.width,
                                                  y: (w.dragY + w.height / 2) / w.parent.height })
            w.dragging = false
        }
        onWheel: e => {
            const s = Math.max(0.6, Math.min(2.2, (w.cfg.s || 1) + (e.angleDelta.y > 0 ? 0.05 : -0.05)))
            if (!w.overlaps(w.x, w.y, s)) SettingsManager.setWidgetCfg(w.wid, { s: s })
        }
    }

    // edit mode: little x to delete a gadget
    Rectangle {
        visible: Ui.editMode && w.cfg.type !== undefined
        x: -22; y: -22; width: 24; height: 24; radius: 12; z: 10
        color: Theme.danger
        Icon { anchors.centerIn: parent; glyph: "\uf00d"; size: 11; color: "white" }
        MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor
                    onClicked: SettingsManager.removeWidget(w.wid) }
    }
}
