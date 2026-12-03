import QtQuick
import QtQuick.Layouts
import qs.components
import qs.services
import qs.settings

// The notification stack: everything stays here until you clear it.
OverlayCard {
    id: win
    cardWidth: 440
    cardHeight: 560
    ns: "haze-notifications"
    onDismissed: Ui.close()

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 22
        spacing: 14

        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            HText { text: "Notifications" + (Notifs.count > 0 ? "  ·  " + Notifs.count : ""); font.pixelSize: Theme.large; font.weight: Font.DemiBold; Layout.fillWidth: true }
            HButton { text: SettingsManager.notify.dnd ? "Quiet: on" : "Quiet"; primary: SettingsManager.notify.dnd; minHeight: 32; padding: 12
                      onClicked: SettingsManager.notify.dnd = !SettingsManager.notify.dnd }
            HButton { text: "Clear all"; minHeight: 32; padding: 12; visible: Notifs.count > 0; onClicked: Notifs.clearAll() }
        }

        ListView {
            id: lv
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 10
            model: Notifs.list
            boundsBehavior: Flickable.StopAtBounds
            delegate: NotifCard { required property var modelData; notif: modelData; width: lv.width; height: implicitHeight }

            Column {
                visible: Notifs.count === 0
                anchors.centerIn: parent
                spacing: 8
                Icon { anchors.horizontalCenter: parent.horizontalCenter; glyph: "\uf0f3"; size: 28; color: Theme.textDim }
                HText { text: "You're all caught up"; dim: true }
            }
        }
    }
}
