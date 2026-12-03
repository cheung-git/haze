pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import qs.settings

// Haze's notification daemon. Every notification lands in the stack (`list`) until it is
// dismissed; `popups` is the short-lived set currently shown as toasts under the bar.
Singleton {
    id: root

    readonly property var list: server.trackedNotifications
    readonly property int count: list.values.length
    property var popups: []
    readonly property bool dnd: SettingsManager.notify.dnd

    NotificationServer {
        id: server
        keepOnReload: false
        bodySupported: true
        bodyMarkupSupported: true
        actionsSupported: true
        imageSupported: true
        persistenceSupported: true
        onNotification: n => {
            n.tracked = true
            if (!SettingsManager.notify.popups) return
            if (root.dnd && n.urgency !== NotificationUrgency.Critical) return
            root.popups = [n].concat(root.popups).slice(0, 4)
            n.closed.connect(() => root.hide(n))
        }
    }

    function hide(n) { popups = popups.filter(x => x !== n) }
    function clearAll() {
        const v = list.values.slice()
        popups = []
        for (const n of v) n.dismiss()
    }
}
