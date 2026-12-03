import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.components
import qs.services
import qs.settings

// Spotlight-style launcher.
//   (empty)    most-used grid
//   text       fuzzy search over installed apps (+ usage boost)
//   .text      every app, A-Z (filtered by text)
//   >text      commands: lock, settings, reload, logout, reboot, shutdown ... or run any shell line
//   =expr      calculator (  =2*(3+4)^2  )
//   Tab/Shift+Tab move, Enter opens, Up/Down walk the history, Esc closes
OverlayCard {
    id: win

    readonly property var pL: SettingsManager.launcher
    readonly property int cols: results.listMode ? 1 : pL.columns
    cardWidth: 760
    cardHeight: 70 + results.panelHeight + 56
    Behavior on cardHeight { NumberAnimation { duration: Theme.normal; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve } }
    ns: "haze-launcher"

    property string query: ""
    property int histPos: -1

    onOpenChanged: if (open) { query = ""; histPos = -1; input.text = ""; results.current = 0; focusTimer.restart() }
    Timer { id: focusTimer; interval: 30; onTriggered: input.input.forceActiveFocus() }
    onDismissed: Ui.close()

    // ------------------------------------------------------------------
    // search logic
    // ------------------------------------------------------------------
    function score(q, s) {
        if (!s) return -1
        q = q.toLowerCase(); s = s.toLowerCase()
        if (s === q) return 1000
        if (s.startsWith(q)) return 800 - s.length
        const at = s.indexOf(q)
        if (at >= 0) return 600 - at
        let qi = 0, sc = 0, last = -2
        for (let i = 0; i < s.length && qi < q.length; i++) {
            if (s[i] === q[qi]) {
                sc += (i === last + 1) ? 8 : 3
                if (i === 0 || " -_.".indexOf(s[i - 1]) >= 0) sc += 6
                last = i; qi++
            }
        }
        return qi === q.length ? sc : -1
    }

    function appItem(e) {
        const ico = e.icon ? Quickshell.iconPath(e.icon, true) : ""
        return { name: e.name, sub: e.genericName || e.comment || "", icon: ico, id: e.id,
                 run: () => { SettingsManager.bumpUsage(e.id); e.execute() } }
    }

    function apps() {
        return DesktopEntries.applications.values.filter(e => !e.noDisplay)
    }

    readonly property var commands: [
        { name: "Lock screen",  sub: "lock",      run: () => Ui.run("lock") },
        { name: "Settings",     sub: "settings",  run: () => Ui.run("settings") },
        { name: "Edit desktop", sub: "edit",      run: () => Ui.run("edit") },
        { name: "Reload Haze",  sub: "reload",    run: () => Quickshell.reload(true) },
        { name: "Log out",      sub: "logout",    run: () => Quickshell.execDetached(["loginctl", "terminate-user", Quickshell.env("USER")]) },
        { name: "Reboot",       sub: "reboot",    run: () => Quickshell.execDetached(["systemctl", "reboot"]) },
        { name: "Shut down",    sub: "shutdown poweroff", run: () => Quickshell.execDetached(["systemctl", "poweroff"]) },
        { name: "Suspend",      sub: "sleep suspend",     run: () => SleepTimer.sleepNow() },
        { name: "Toggle auto-sleep", sub: "sleep idle timer", run: () => SleepTimer.setEnabled(!SleepTimer.enabled) }
    ]

    function calc(expr) {
        const clean = expr.replace(/\s+/g, "").replace(/\^/g, "**").replace(/,/g, ".")
        if (clean === "" || !/^[0-9+\-*/().%e*]+$/.test(clean)) return null
        try {
            const v = eval(clean)
            return (typeof v === "number" && isFinite(v)) ? v : null
        } catch (e) { return null }
    }

    readonly property string mode: query.startsWith(">") ? "cmd"
                                 : query.startsWith("=") ? "calc"
                                 : query.startsWith(".") ? "all"
                                 : query === "" ? "recent" : "search"

    readonly property var items: {
        const q = query.replace(/^[>=.]\s*/, "")
        if (mode === "recent") {
            const usage = pL.usage
            const list = apps().map(e => ({ e, n: usage[e.id] || 0 })).sort((a, b) => b.n - a.n)
            return list.slice(0, pL.columns * pL.rows).map(x => appItem(x.e))
        }
        if (mode === "all") {
            return apps().filter(e => q === "" || score(q, e.name) >= 0)
                         .sort((a, b) => a.name.localeCompare(b.name)).map(appItem)
        }
        if (mode === "cmd") {
            const hit = commands.filter(c => q === "" || score(q, c.name) >= 0 || score(q, c.sub) >= 0)
            if (q !== "") hit.push({ name: "Run  " + q, sub: "shell command",
                                     run: () => Quickshell.execDetached(["sh", "-c", q]) })
            return hit
        }
        if (mode === "calc") {
            const v = calc(q)
            return [{ name: v === null ? "…" : "" + v, sub: q === "" ? "type an expression" : q,
                      glyph: "", run: () => { if (v !== null) Quickshell.execDetached(["wl-copy", "" + v]) } }]
        }
        // fuzzy
        const usage = pL.usage
        const scored = []
        for (const e of apps()) {
            let s = Math.max(score(q, e.name), score(q, e.genericName) * 0.8, score(q, e.id) * 0.4)
            for (const k of (e.keywords || [])) s = Math.max(s, score(q, k) * 0.5)
            if (s >= 0) scored.push({ e, s: s + Math.min((usage[e.id] || 0) * 2, 40) })
        }
        return scored.sort((a, b) => b.s - a.s).slice(0, 40).map(x => appItem(x.e))
    }

    function launch(item) {
        if (!item) return
        const h = query.trim()
        if (h !== "" && mode !== "calc") {
            const hist = pL.history.filter(x => x !== h)
            hist.unshift(h)
            pL.history = hist.slice(0, 30)
        }
        item.run()
        Ui.close()
    }

    // ------------------------------------------------------------------
    // UI
    // ------------------------------------------------------------------
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 18
        spacing: 14

        // search pill
        HField {
            id: input
            Layout.fillWidth: true
            implicitHeight: 46
            icon: ""
            placeholder: "Search apps…"
            onEdited: t => { win.query = t; results.current = 0; win.histPos = -1 }
            onAccepted: win.launch(win.items[results.current])

            Rectangle {                                       // mode chip
                anchors.right: parent.right; anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                height: 24; width: chip.implicitWidth + 22; radius: 12
                color: Theme.accentSoft
                HText {
                    id: chip; anchors.centerIn: parent
                    text: ({ recent: "apps", search: "apps", all: "all apps", cmd: "commands", calc: "calc" })[win.mode]
                    font.pixelSize: Theme.small; color: Theme.accentSoftText
                }
            }

            onTabPressed: results.step(1)
            onBacktabPressed: results.step(-1)
            onUpPressed: win.history(1)
            onDownPressed: win.history(-1)
        }

        HText {
            visible: win.mode === "recent"
            text: "MOST USED"
            dim: true
            font.pixelSize: Theme.small - 1
            font.letterSpacing: 1.6
            font.weight: Font.DemiBold
            leftPadding: 6
        }

        // results
        GridView {
            id: results
            Layout.fillWidth: true
            Layout.preferredHeight: panelHeight
            clip: true
            interactive: false
            model: win.items
            property int current: 0
            readonly property bool listMode: win.mode === "cmd" || win.mode === "calc" || win.mode === "search"
            cellWidth: width / win.cols
            cellHeight: listMode ? 52 : 112
            readonly property int visibleRows: listMode ? Math.min(7, Math.max(1, win.items.length))
                                                        : Math.max(1, Math.min(win.pL.rows, Math.ceil(win.items.length / win.cols)))
            readonly property real panelHeight: visibleRows * cellHeight + (win.mode === "all" ? 0 : 0)

            function step(d) {
                const n = win.items.length
                if (n === 0) return
                current = (current + d + n) % n
                positionViewAtIndex(current, GridView.Contain)
            }

            delegate: Item {
                id: tile
                required property var modelData
                required property int index
                width: results.cellWidth; height: results.cellHeight
                readonly property bool sel: results.current === index

                Rectangle {
                    anchors.fill: parent; anchors.margins: 4
                    radius: results.listMode ? height / 2 : 22
                    color: tile.sel ? Theme.accentSoft : "transparent"
                    border.width: tile.sel ? 1 : 0
                    border.color: Theme.borderStrong
                    Behavior on color { ColorAnimation { duration: Theme.fast } }
                    scale: ma.pressed ? 0.97 : 1
                    Behavior on scale { NumberAnimation { duration: 80 } }

                    // ---- grid tile ----
                    Column {
                        visible: !results.listMode
                        anchors.centerIn: parent
                        spacing: 8
                        Item {
                            width: 52; height: 52
                            anchors.horizontalCenter: parent.horizontalCenter
                            Image {
                                id: gi; anchors.fill: parent
                                source: tile.modelData.icon || ""
                                sourceSize: Qt.size(104, 104)
                                visible: status === Image.Ready
                                smooth: true
                            }
                            Icon { visible: !gi.visible; anchors.centerIn: parent; glyph: tile.modelData.glyph || ""; size: 30; color: Theme.accent }
                        }
                        HText {
                            width: results.cellWidth - 24
                            text: tile.modelData.name
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideRight
                            font.pixelSize: Theme.small
                            color: tile.sel ? Theme.accentSoftText : Theme.text
                        }
                    }

                    // ---- list row ----
                    Row {
                        visible: results.listMode
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left; anchors.leftMargin: 14
                        spacing: 12
                        Item {
                            width: 30; height: 30
                            Image {
                                id: li; anchors.fill: parent
                                source: tile.modelData.icon || ""
                                sourceSize: Qt.size(60, 60)
                                visible: status === Image.Ready
                            }
                            Icon { visible: !li.visible; anchors.centerIn: parent; size: 18; color: Theme.accent
                                   glyph: tile.modelData.glyph || "" }
                        }
                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            HText { text: tile.modelData.name; color: tile.sel ? Theme.accentSoftText : Theme.text }
                            HText { visible: text !== ""; text: tile.modelData.sub; dim: true; font.pixelSize: Theme.small - 1 }
                        }
                    }

                    MouseArea {
                        id: ma
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: results.current = tile.index
                        onClicked: win.launch(tile.modelData)
                    }
                }
            }

        }

        Item { Layout.fillHeight: true }

        // key hints
        Row {
            Layout.alignment: Qt.AlignHCenter
            spacing: 18
            Repeater {
                model: [["↑↓", "history"], ["tab", "move"], ["↵", "open"], [".", "all apps"], [">", "commands"], ["=", "calc"]]
                delegate: Row {
                    required property var modelData
                    spacing: 6
                    HText { text: modelData[0]; color: Theme.accent2; font.pixelSize: Theme.small - 1; font.weight: Font.DemiBold; font.family: Theme.mono }
                    HText { text: modelData[1]; dim: true; font.pixelSize: Theme.small - 1 }
                }
            }
        }
    }

    function history(dir) {
        const h = pL.history
        if (h.length === 0) return
        histPos = Math.max(-1, Math.min(h.length - 1, histPos + dir))
        const t = histPos >= 0 ? h[histPos] : ""
        input.text = t
        query = t
        input.input.cursorPosition = t.length
        results.current = 0
    }
}
