pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.I3
import qs.settings

// Thin compositor abstraction so widgets never care whether this is Hyprland or Sway.
// `workspaces` is always a plain array of { id, name, active, urgent } sorted by id.
Singleton {
    id: root

    readonly property string kind: SettingsManager.compositor
    property var workspaces: []
    property int activeId: 1
    readonly property int shown: 5          // always show at least this many dots

    function refresh() {
        const out = []
        let active = 1
        if (kind === "hyprland") {
            for (const w of Hyprland.workspaces.values)
                if (w.id > 0) out.push({ id: w.id, name: w.name, active: w.focused, urgent: w.urgent, occupied: true })
            if (Hyprland.focusedWorkspace) active = Hyprland.focusedWorkspace.id
        } else if (kind === "sway") {
            for (const w of I3.workspaces.values)
                out.push({ id: w.number, name: w.name, active: w.focused, urgent: w.urgent, occupied: true })
            const f = I3.focusedWorkspace
            if (f) active = f.number
        }
        // pad with empty workspaces so the pill keeps a stable shape
        const have = new Set(out.map(w => w.id))
        for (let i = 1; i <= shown; i++)
            if (!have.has(i)) out.push({ id: i, name: "" + i, active: false, urgent: false, occupied: false })
        out.sort((a, b) => a.id - b.id)
        workspaces = out
        activeId = active
    }

    function go(id) {
        if (kind === "hyprland") Hyprland.dispatch("workspace " + id)
        else if (kind === "sway") I3.dispatch("workspace number " + id)
    }

    Connections {
        target: Hyprland.workspaces
        function onValuesChanged() { root.refresh() }
    }
    Connections {
        target: Hyprland
        function onFocusedWorkspaceChanged() { root.refresh() }
    }
    Connections {
        target: I3.workspaces
        function onValuesChanged() { root.refresh() }
    }
    Connections {
        target: I3
        function onFocusedWorkspaceChanged() { root.refresh() }
    }
    Component.onCompleted: refresh()
}
