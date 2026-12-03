import QtQuick
import qs.components
import qs.services
import qs.settings

// The open widget tray: a card over the desktop showing every widget stored in it.
Item {
    id: tp
    readonly property string tid: Ui.openTray
    readonly property bool exists: tid !== "" && SettingsManager.widgetCfg(tid).type === "tray"
    readonly property var members: exists ? SettingsManager.trayMembers(tid) : []
    visible: opacity > 0
    opacity: exists ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: Theme.normal } }
    z: 50

    Rectangle { anchors.fill: parent; color: "black"; opacity: 0.35 }
    MouseArea { anchors.fill: parent; onClicked: Ui.openTray = "" }

    GlassCard {
        id: card
        anchors.centerIn: parent
        width: Math.min(tp.width - 120, Math.max(420, flow.implicitWidth + 56))
        height: Math.min(tp.height - 120, head.height + view.contentHeight + 64)
        scale: tp.exists ? 1 : 0.92
        Behavior on scale { NumberAnimation { duration: Theme.normal; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve } }
        MouseArea { anchors.fill: parent }          // clicks on the card don't close it

        Row {
            id: head
            x: 28; y: 22; width: parent.width - 56; height: 30
            HText { text: "Tray"; font.pixelSize: Theme.large; font.weight: Font.DemiBold; anchors.verticalCenter: parent.verticalCenter }
            Item { width: parent.width - 60 - closeBtn.width; height: 1 }
            HButton { id: closeBtn; icon: ""; minHeight: 30; anchors.verticalCenter: parent.verticalCenter; onClicked: Ui.openTray = "" }
        }
        HText { visible: tp.members.length === 0; anchors.centerIn: parent; dim: true; horizontalAlignment: Text.AlignHCenter
                text: "Empty.\nIn edit mode, drag a widget onto the tray to store it here." }
        Flickable {
            id: view
            x: 28; y: head.y + head.height + 18
            width: parent.width - 56; height: parent.height - y - 24
            contentWidth: width; contentHeight: flow.height
            clip: true; boundsBehavior: Flickable.StopAtBounds
            Flow {
                id: flow
                width: view.width
                spacing: 18
                Repeater {
                    model: tp.members
                    delegate: Item {
                        id: cell
                        required property string modelData
                        readonly property bool lockMode: true            // gadgets inside drop their wallpaper blur
                        readonly property var cfg: SettingsManager.widgetCfg(modelData)
                        width: ld.item ? ld.item.width : 0
                        height: ld.item ? ld.item.height : 0
                        Loader {
                            id: ld
                            source: Qt.resolvedUrl("../widgets/gadgets/" + Gadgets.file(cell.cfg.type))
                            onLoaded: item.wid = cell.modelData
                        }
                        Rectangle {                                       // take it out of the tray
                            x: parent.width - 18; y: -10; width: 28; height: 28; radius: 14; z: 5
                            color: Theme.accent
                            Icon { anchors.centerIn: parent; glyph: ""; size: 11; color: Theme.accentText }
                            MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor
                                        onClicked: SettingsManager.takeOut(cell.modelData) }
                        }
                    }
                }
            }
        }
    }
}
