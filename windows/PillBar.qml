import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.components
import qs.services
import qs.settings

// The top bar. One PanelWindow per screen, four looks driven by SettingsManager.bar.mode:
//
//   island    : separate floating pills, one per module, gaps between them
//   notch     : one compact pill hanging from the top edge (flat top, rounded bottom)
//   attached  : one full-width bar glued to the top edge (rounded bottom corners)
//   off       : no bar (popups, desktop widgets and hot corners still work)
//
// Module order lives in settings (bar.left / bar.center / bar.right), so the Settings app can
// rearrange it without anyone touching a file. Input is masked to the visible pills so the
// transparent parts of the window never swallow clicks.
PanelWindow {
    id: bar

    required property var modelData
    screen: modelData

    readonly property var pB: SettingsManager.bar
    readonly property string mode: pB.mode
    readonly property bool custom: mode === "custom"
    readonly property bool atBottom: custom && pB.position === "bottom"
    readonly property bool island: mode === "island" || mode === "custom"
    readonly property bool notch: mode === "notch"
    readonly property bool attached: mode === "attached"
    // running timers / alarms show up next to the clock even if "timers" was never placed in Settings
    readonly property bool hasTimers: [].concat(pB.left, pB.center, pB.right).indexOf("timers") >= 0
    readonly property var centerIds: hasTimers ? pB.center : pB.center.concat(["timers"])
    readonly property var notchIds: pB.left.concat(pB.center, hasTimers ? [] : ["timers"], pB.right)
    readonly property int  gap: attached || notch ? 0 : pB.margin

    // auto-hide: reveal on hover (the input mask shrinks to a 3px strip while hidden)
    readonly property bool revealed: !pB.autoHide || hover.hovered || Ui.panel !== "" || holdTimer.running
    Timer { id: holdTimer; interval: 500 }
    Connections { target: hover; function onHoveredChanged() { if (!hover.hovered) holdTimer.restart() } }

    visible: mode !== "off"
    color: "transparent"
    anchors { top: !atBottom; bottom: atBottom; left: true; right: true }
    margins.top: atBottom ? 0 : gap
    margins.bottom: atBottom ? gap : 0
    readonly property real sideMargin: attached ? 0 : custom && screen
        ? Math.max(pB.margin, screen.width * (1 - pB.widthPct) / 2) : pB.margin
    margins.left: sideMargin
    margins.right: sideMargin
    implicitHeight: pB.height
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: pB.autoHide ? 0 : pB.height + gap

    WlrLayershell.namespace: "haze-bar"
    WlrLayershell.layer: WlrLayer.Top

    // input only where something is drawn
    mask: Region {
        Region { item: !bar.revealed ? strip : (bar.notch ? null : leftGroup) }
        Region { item: bar.revealed && !bar.notch ? midGroup : null }
        Region { item: bar.revealed && !bar.notch ? rightGroup : null }
        Region { item: bar.revealed && !bar.island ? bgItem : null }
    }

    Item {
        id: content
        anchors.fill: parent
        // glass children read these to find their wallpaper slice
        property var hazeCtx: ({ screen: bar.screen ? bar.screen.name : "", x: bar.margins.left,
                                 y: bar.atBottom && bar.screen ? bar.screen.height - bar.height - bar.gap : bar.margins.top,
                                 w: bar.screen ? bar.screen.width : 1920,
                                 h: bar.screen ? bar.screen.height : 1080 })

        y: bar.revealed ? 0 : (bar.atBottom ? 1 : -1) * (bar.height + bar.gap + 4)
        Behavior on y { NumberAnimation { duration: Theme.normal; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve } }

        HoverHandler { id: hover }

        // tell menus where the middle pill is (they grow out of it)
        function publishCenter() {
            if (!bar.screen || !Ui.isTarget(bar.screen)) return
            const g = bar.notch ? notchGroup : midGroup
            const m = g.mapToItem(null, 0, 0)
            Ui.centerRect = { x: m.x + hazeCtx.x, y: m.y + hazeCtx.y, w: g.width, h: g.height, screen: hazeCtx.screen }
        }
        Timer { interval: 400; running: true; repeat: true; onTriggered: content.publishCenter() }

        Item { id: strip; width: parent.width; height: 3; y: bar.height + bar.gap }   // hover strip while hidden

        // shared background for notch / attached
        PillWidget {
            id: bgItem
            visible: !bar.island
            family: "bar"
            minHeight: bar.pB.height
            radiusTL: 0; radiusTR: 0
            radiusBL: bar.attached ? Theme.radius(height) * 0.6 : Theme.radius(height)
            radiusBR: radiusBL
            height: bar.pB.height
            width: bar.attached ? parent.width : notchGroup.implicitWidth + 40
            x: bar.attached ? 0 : (parent.width - width) / 2
            Behavior on width { NumberAnimation { duration: Theme.normal; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve } }
        }

        // ---- island + attached: three groups ----
        BarGroup {
            id: leftGroup
            visible: !bar.notch
            ids: bar.pB.left
            pills: bar.island
            anchors.left: parent.left
            anchors.leftMargin: bar.attached ? 14 : 0
            height: parent.height
        }
        BarGroup {
            id: midGroup
            visible: !bar.notch
            ids: bar.centerIds
            pills: bar.island
            anchors.horizontalCenter: parent.horizontalCenter
            height: parent.height
        }
        BarGroup {
            id: rightGroup
            visible: !bar.notch
            ids: bar.pB.right
            pills: bar.island
            anchors.right: parent.right
            anchors.rightMargin: bar.attached ? 14 : 0
            height: parent.height
        }

        // ---- notch: everything in one centred group ----
        BarGroup {
            id: notchGroup
            visible: bar.notch
            ids: bar.notchIds
            pills: false
            anchors.horizontalCenter: parent.horizontalCenter
            height: parent.height
        }
    }
}
