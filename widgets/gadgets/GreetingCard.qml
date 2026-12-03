import QtQuick
import Quickshell
import qs.components
import qs.services
import qs.settings

// Time-of-day greeting with today's agenda underneath.
Gadget {
    id: card
    implicitWidth: 314
    implicitHeight: col.implicitHeight + 40

    SystemClock { id: clk; precision: SystemClock.Minutes }

    readonly property int hour: clk.date.getHours()
    readonly property string hello: hour < 5 ? "Hey, night owl" : hour < 7 ? "Early start" : hour < 12 ? "Good morning"
                                  : hour < 17 ? "Good afternoon" : hour < 21 ? "Good evening" : "Good night"
    readonly property string autoLine: hour < 5 ? "Up late?" : hour < 7 ? "Early bird." : hour < 12 ? "Make it a good one."
                                     : hour < 17 ? "Keep it rolling." : hour < 21 ? "Winding down?" : "Almost bedtime."
    readonly property string iconGlyph: (hour >= 5 && hour < 17) ? "" : ""
    readonly property string who: {
        const n = SettingsManager.general.userName !== "" ? SettingsManager.general.userName : (Quickshell.env("USER") || "")
        return n !== "" ? n.charAt(0).toUpperCase() + n.slice(1) : "friend"
    }
    readonly property string line: (SettingsManager.general.autoTagline || SettingsManager.general.tagline === "")
                                   ? autoLine : SettingsManager.general.tagline
    readonly property var todays: Store.eventsOn(clk.date)
    readonly property var openTasks: Store.tasks.filter(t => !t.done)

    Column {
        id: col
        x: 22; y: 20
        width: 270
        spacing: 6

        Row {
            spacing: 8
            Rectangle { width: 26; height: 26; radius: 13; color: Theme.accentSoft
                        Icon { anchors.centerIn: parent; glyph: card.iconGlyph; size: 13; color: Theme.accent } }
            HText { anchors.verticalCenter: parent.verticalCenter; text: card.hello; dim: true; font.pixelSize: Theme.small + 1 }
        }
        HText { text: card.who; font.pixelSize: Theme.huge; font.weight: Font.DemiBold }
        HText { text: card.line; color: Theme.accent; font.pixelSize: Theme.small + 1; font.weight: Font.Medium }

        Item { width: 1; height: 6 }
        Rectangle { width: 270; height: 1; color: Theme.alpha(Theme.textDim, 0.22) }
        Item { width: 1; height: 2 }

        HText { text: Qt.formatDate(clk.date, "dddd, MMM d"); font.pixelSize: Theme.small + 1; font.weight: Font.DemiBold }
        Repeater {
            model: card.todays.slice(0, 3)
            delegate: Row {
                required property var modelData
                spacing: 8
                HText { text: modelData.start; mono: true; dim: true; font.pixelSize: Theme.small - 1 }
                HText { text: modelData.title; font.pixelSize: Theme.small - 1; elide: Text.ElideRight; width: 200 }
            }
        }
        Repeater {
            model: card.openTasks.slice(0, 3)
            delegate: Row {
                required property var modelData
                spacing: 8
                HText { text: "›"; dim: true; font.pixelSize: Theme.small - 1 }
                HText { text: modelData.title; dim: true; font.pixelSize: Theme.small - 1; elide: Text.ElideRight; width: 220 }
            }
        }
        HText { visible: card.todays.length === 0 && card.openTasks.length === 0
                text: "Nothing planned. Enjoy the quiet."; dim: true; font.pixelSize: Theme.small - 1 }
    }
}
