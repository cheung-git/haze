import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.settings

// Full-screen overlay hosting one card that GROWS OUT OF THE PILL that opened it
// (dynamic-island style): the card starts as the pill's rectangle, springs open to its full
// size under the bar, and the content fades in once there is room. Closing shrinks it back.
// Opened from somewhere else (hot corner, shortcut)? It grows from the top-centre of the bar.
//
//   OverlayCard { open: Ui.panel === "launcher"; cardWidth: 720; cardHeight: 360; ...content... }
PanelWindow {
    id: win

    property bool open: false
    property int cardWidth: 600
    property int cardHeight: 400
    property string place: "top"            // top (under the bar) | center
    property real scrim: 0.18
    property string ns: "haze-popup"
    property bool cardGlass: true
    default property alias content: body.data
    property alias card: card
    signal dismissed()

    // 0 = collapsed into the pill, 1 = fully open (smooth glide, no overshoot)
    property real p: open ? 1 : 0
    Behavior on p {
        NumberAnimation {
            duration: win.open ? Math.round(Theme.normal * 1.15) : Math.round(Theme.normal * 0.75)
            easing.type: Easing.BezierSpline
            easing.bezierCurve: win.open ? Theme.flowIn : Theme.flowOut
        }
    }
    // Stay mapped: unmapping and re-mapping a layer surface costs a compositor round-trip on every
    // open. While closed the window takes no input (empty mask) and draws nothing (root hidden).
    visible: true
    mask: Region {
        x: 0; y: 0
        width: win.open ? win.width : 0
        height: win.open ? win.height : 0
    }

    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: ns
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    property var hazeCtx: ({ x: 0, y: 0, w: win.width, h: win.height })
    onWidthChanged: hazeCtx = ({ x: 0, y: 0, w: width, h: height })
    onHeightChanged: hazeCtx = ({ x: 0, y: 0, w: width, h: height })

    function close() { dismissed() }

    // ---- geometry: from the source pill to the target card ----
    property var snap: null
    onOpenChanged: if (open) snap = Ui.centerOrigin(win.width)
    readonly property real barBottom: SettingsManager.bar.height + SettingsManager.bar.margin * 2 + 4
    readonly property var o: snap ? snap : ({ x: width / 2 - 70, y: SettingsManager.bar.margin,
                                              w: 140, h: SettingsManager.bar.height })   // always the middle pill
    readonly property real tw: Math.min(cardWidth, width - 32)
    readonly property real th: Math.min(cardHeight, height - barBottom - 20)
    readonly property real tx: (width - tw) / 2
    readonly property real ty: place === "center" ? (height - th) / 2 : barBottom
    readonly property real pc: Math.max(0, Math.min(1, p))

    Item {
        id: root
        anchors.fill: parent
        visible: win.p > 0.001
        focus: true
        Keys.onEscapePressed: win.close()
        property var hazeCtx: win.hazeCtx

        Rectangle {                              // scrim
            anchors.fill: parent
            color: "black"
            opacity: win.pc * win.scrim
        }
        MouseArea { anchors.fill: parent; onClicked: win.close() }

        Item {
            id: card
            x: win.o.x + (win.tx - win.o.x) * win.p
            y: win.o.y + (win.ty - win.o.y) * win.p
            width: Math.max(1, win.o.w + (win.tw - win.o.w) * win.p)
            height: Math.max(1, win.o.h + (win.th - win.o.h) * win.p)
            clip: true
            readonly property real r: Math.min(height / 2, (win.o.h / 2) * (1 - win.pc) + 30 * win.pc)

            FrostedGlass {
                anchors.fill: parent
                rTL: card.r; rTR: card.r; rBL: card.r; rBR: card.r
                visible: win.cardGlass && active
            }
            Rectangle {
                anchors.fill: parent
                radius: card.r
                color: Theme.popupFill
                border.width: Theme.borderPx
                border.color: Theme.border
            }
            // glass sheen: a faint highlight along the top edge (static, costs nothing per frame)
            Rectangle {
                anchors.fill: parent
                radius: card.r
                opacity: win.cardGlass ? 1 : 0
                gradient: Gradient {
                    GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.10) }
                    GradientStop { position: 0.35; color: Qt.rgba(1, 1, 1, 0.02) }
                    GradientStop { position: 1.0; color: "transparent" }
                }
            }
            MouseArea { anchors.fill: parent }   // swallow clicks so they don't dismiss

            // content lives at its final size and simply fades in as the card opens
            Item {
                id: body
                width: win.tw
                height: win.th
                x: (card.width - width) / 2
                y: 0
                opacity: Math.max(0, Math.min(1, (win.p - 0.15) / 0.6))
                scale: 0.94 + 0.06 * opacity
                transformOrigin: Item.Top
            }
        }
    }
}
