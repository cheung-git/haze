import QtQuick
import qs.services
import qs.settings

// Base container for everything pill-shaped in Haze.
//
//   PillWidget {
//       interactive: true
//       onClicked: Ui.toggle("calendar")
//       HText { text: "hello" }          // children are laid out in a centred Row
//   }
//
// Features: frosted-glass backdrop, translucent fill (opacity slider per family), palette-driven
// border, hover lift + tint, press squish, accent mode, per-corner radii (for notch/attached bars).
Item {
    id: root

    // "bar" | "widget" | "popup"  -> which opacity slider drives the fill
    property string family: "bar"
    property bool glass: true
    property bool accented: false      // solid accent fill
    property bool selected: false      // soft accent-container fill
    property bool interactive: false
    property bool plain: false         // no background at all (used inside notch / attached bars)
    property real padding: 12
    property real vPadding: 4
    property real minHeight: SettingsManager.bar.height
    property real spacing: 8

    // corner overrides; -1 = follow the global radius setting
    property real radiusTL: -1
    property real radiusTR: -1
    property real radiusBL: -1
    property real radiusBR: -1
    readonly property real baseRadius: Theme.radius(height)
    readonly property real rTL: radiusTL >= 0 ? radiusTL : baseRadius
    readonly property real rTR: radiusTR >= 0 ? radiusTR : baseRadius
    readonly property real rBL: radiusBL >= 0 ? radiusBL : baseRadius
    readonly property real rBR: radiusBR >= 0 ? radiusBR : baseRadius

    readonly property bool hovered: hover.hovered
    readonly property bool pressed: tap.pressed
    signal clicked()
    signal rightClicked()
    signal scrolled(int delta)

    default property alias content: row.data
    property alias row: row

    implicitWidth: row.implicitWidth + padding * 2
    implicitHeight: Math.max(minHeight, row.implicitHeight + vPadding * 2)

    scale: pressed ? 0.96 : (interactive && hovered ? Theme.hoverScale : 1.0)
    Behavior on scale { NumberAnimation { duration: Theme.fast; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.flowIn } }

    FrostedGlass {
        anchors.fill: parent
        visible: root.glass && active && !root.plain
        rTL: root.rTL; rTR: root.rTR; rBL: root.rBL; rBR: root.rBR
    }

    // translucent tint
    Rectangle {
        id: fill
        anchors.fill: parent
        visible: !root.plain
        topLeftRadius: root.rTL; topRightRadius: root.rTR
        bottomLeftRadius: root.rBL; bottomRightRadius: root.rBR
        color: root.accented ? Theme.accent
             : root.selected ? Theme.accentSoft
             : root.family === "popup" ? Theme.popupFill
             : root.family === "widget" ? Theme.widgetFill : Theme.barFill
        Behavior on color { ColorAnimation { duration: Theme.normal } }
    }

    // glass sheen (top-edge highlight, static)
    Rectangle {
        anchors.fill: parent
        visible: root.glass && !root.plain
        topLeftRadius: root.rTL; topRightRadius: root.rTR
        bottomLeftRadius: root.rBL; bottomRightRadius: root.rBR
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.09) }
            GradientStop { position: 0.5; color: Qt.rgba(1, 1, 1, 0.0) }
        }
    }

    // hover tint
    Rectangle {
        anchors.fill: parent
        topLeftRadius: root.rTL; topRightRadius: root.rTR
        bottomLeftRadius: root.rBL; bottomRightRadius: root.rBR
        color: Theme.hoverFill
        opacity: root.interactive && root.hovered ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.fast; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve } }
    }

    // border (brightens to the accent on hover)
    Rectangle {
        anchors.fill: parent
        topLeftRadius: root.rTL; topRightRadius: root.rTR
        bottomLeftRadius: root.rBL; bottomRightRadius: root.rBR
        visible: !root.plain
        color: "transparent"
        border.width: Theme.borderPx
        border.color: root.interactive && root.hovered ? Theme.borderStrong : Theme.border
        Behavior on border.color { ColorAnimation { duration: Theme.fast } }
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: root.spacing
    }

    HoverHandler {
        id: hover
        enabled: root.interactive && !Dbg.has("handlers")
        cursorShape: Qt.PointingHandCursor
    }
    // left click fires on PRESS, so the popup starts the moment the press animation does
    TapHandler {
        id: tap
        enabled: root.interactive && !Dbg.has("handlers")
        acceptedButtons: Qt.LeftButton
        onPressedChanged: if (pressed) root.clicked()
    }
    TapHandler {
        enabled: root.interactive && !Dbg.has("handlers")
        acceptedButtons: Qt.RightButton
        onTapped: root.rightClicked()
    }
    WheelHandler {
        enabled: root.interactive && !Dbg.has("handlers")
        onWheel: e => root.scrolled(e.angleDelta.y)
    }
}
