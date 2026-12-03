import QtQuick
import QtQuick.Effects
import qs.services
import qs.settings

// Compositor-independent "blur behind": Haze owns the wallpaper, so each glass surface just
// draws the matching slice of a blurred copy of it. Works on Hyprland, Sway, KDE... (wallpaper
// only - it cannot blur other windows; use blurMode = "compositor" for that, see README).
//
// The surface finds its screen position through the nearest ancestor that declares
//   property var hazeCtx: ({ x: <window x on screen>, y: <window y>, w: <screen w>, h: <screen h> })
Item {
    id: g

    property real rTL: 0
    property real rTR: 0
    property real rBL: 0
    property real rBR: 0
    property bool allow: true
    property real strength: SettingsManager.appearance.blurStrength

    readonly property bool active: allow && !Dbg.has("glass") && SettingsManager.appearance.blurMode === "shell"
                                   && SettingsManager.general.wallpaper !== ""
    visible: active

    property real sx: 0
    property real sy: 0
    property real sw: 1920
    property real sh: 1080

    function sync() {
        let p = parent
        while (p) {
            if (p.hazeCtx !== undefined) {
                const c = p.hazeCtx
                const m = g.mapToItem(null, 0, 0)
                sx = m.x + c.x; sy = m.y + c.y; sw = c.w; sh = c.h
                return
            }
            p = p.parent
        }
    }
    Component.onCompleted: Qt.callLater(sync)
    onXChanged: sync()
    onYChanged: sync()
    onWidthChanged: sync()
    onHeightChanged: sync()
    onVisibleChanged: if (visible) sync()

    Loader {
        anchors.fill: parent
        active: g.active
        sourceComponent: glassContent
    }

    Component {
        id: glassContent
        Item {
            // the oversized wallpaper, shifted so that only this item's slice shows
            Item {
                id: crop
                anchors.fill: parent
                clip: true
                visible: false
                layer.enabled: g.active
                Image {
                    x: -g.sx; y: -g.sy
                    width: g.sw; height: g.sh
                    source: g.active ? "file://" + SettingsManager.general.wallpaper : ""
                    fillMode: Image.PreserveAspectCrop
                    sourceSize: Qt.size(g.sw / 3, g.sh / 3)       // decode small: it gets blurred anyway
                    asynchronous: true
                    smooth: true
                }
            }

            Rectangle {
                id: maskRect
                anchors.fill: parent
                topLeftRadius: g.rTL; topRightRadius: g.rTR
                bottomLeftRadius: g.rBL; bottomRightRadius: g.rBR
                layer.enabled: true
                visible: false
            }

            MultiEffect {
                anchors.fill: parent
                source: crop
                autoPaddingEnabled: false
                blurEnabled: true
                blurMax: 48
                blur: g.strength
                saturation: 0.25
                brightness: -0.05
                maskEnabled: true
                maskSource: maskRect
            }

        }
    }
}
