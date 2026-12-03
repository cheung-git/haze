import QtQuick
import QtQuick.Layouts
import qs.services
import qs.settings

// Editable list of keyboard shortcuts: one line each (combo, action, remove).
// Type a combo like "Super + Shift + L", or press Record and hit the keys.
// Written to your Hyprland config by scripts/hypr-integrate.sh; any older binding on the
// same keys (rofi, wofi...) is unbound first so only Haze answers.
SettingsGroup {
    id: kb
    title: "Shortcuts"
    property bool linked: false
    signal apply(string text)

    property int recording: -1
    property int openIdx: -1
    readonly property var list: SettingsManager.keys.list
    readonly property var actions: [
        { id: "launcher", t: "Launcher" }, { id: "calendar", t: "Calendar" }, { id: "weather", t: "Weather" },
        { id: "settings", t: "Settings" }, { id: "notifications", t: "Notifications" }, { id: "power", t: "Power menu" },
        { id: "lock", t: "Lock screen" }, { id: "dnd", t: "Do not disturb" }, { id: "edit", t: "Edit widgets" },
        { id: "nextWallpaper", t: "Next wallpaper" }, { id: "cmd", t: "Run command…" }
    ]
    readonly property var defaults: [
        { x: "Super + Space", a: "launcher", c: "" }, { x: "Super + C", a: "calendar", c: "" },
        { x: "Super + W", a: "weather", c: "" }, { x: "Super + comma", a: "settings", c: "" },
        { x: "Super + Shift + L", a: "lock", c: "" }
    ]
    function actionTitle(a) { for (const x of actions) if (x.id === a) return x.t; return a }
    function save(l) { SettingsManager.keys.list = l; applyT.restart() }
    function patch(i, p) { const l = list.slice(); if (i < 0 || i >= l.length) return; l[i] = Object.assign({}, l[i], p); save(l) }
    function cycle(i, d) {
        const cur = list[i] ? list[i].a : "launcher"
        let at = 0
        for (let k = 0; k < actions.length; k++) if (actions[k].id === cur) at = k
        patch(i, { a: actions[(at + d + actions.length) % actions.length].id })
    }
    function remove(i) { openIdx = -1; recording = -1; Qt.callLater(() => { const l = kb.list.slice(); if (i < l.length) { l.splice(i, 1); kb.save(l) } }) }
    function add() { const l = list.slice(); l.push({ x: "", a: "launcher", c: "" }); save(l) }
    function reset() { openIdx = -1; recording = -1; save(defaults.slice()) }

    function keyName(k) {
        if (k >= Qt.Key_A && k <= Qt.Key_Z) return String.fromCharCode(k)
        if (k >= Qt.Key_0 && k <= Qt.Key_9) return String.fromCharCode(k)
        if (k >= Qt.Key_F1 && k <= Qt.Key_F12) return "F" + (k - Qt.Key_F1 + 1)
        const m = {}
        m[Qt.Key_Space] = "Space"; m[Qt.Key_Comma] = "comma"; m[Qt.Key_Period] = "period"
        m[Qt.Key_Return] = "Return"; m[Qt.Key_Enter] = "Return"; m[Qt.Key_Tab] = "Tab"
        m[Qt.Key_Left] = "left"; m[Qt.Key_Right] = "right"; m[Qt.Key_Up] = "up"; m[Qt.Key_Down] = "down"
        m[Qt.Key_Minus] = "minus"; m[Qt.Key_Equal] = "equal"; m[Qt.Key_Slash] = "slash"
        m[Qt.Key_Backslash] = "backslash"; m[Qt.Key_Semicolon] = "semicolon"; m[Qt.Key_Apostrophe] = "apostrophe"
        m[Qt.Key_BracketLeft] = "bracketleft"; m[Qt.Key_BracketRight] = "bracketright"; m[Qt.Key_QuoteLeft] = "grave"
        m[Qt.Key_Print] = "Print"
        return m[k] || ""
    }
    Timer { id: applyT; interval: 600; onTriggered: kb.apply(SettingsManager.bindsText()) }

    // one shared key catcher (lives as long as the group, so rows can come and go safely)
    Item {
        id: cap; width: 0; height: 0
        Keys.onPressed: e => {
            if (kb.recording < 0) return
            e.accepted = true
            if (e.key === Qt.Key_Escape) { kb.recording = -1; return }
            const n = kb.keyName(e.key)
            if (n === "") return                              // a modifier on its own: keep waiting
            const parts = []
            if (e.modifiers & Qt.MetaModifier) parts.push("Super")
            if (e.modifiers & Qt.ControlModifier) parts.push("Ctrl")
            if (e.modifiers & Qt.AltModifier) parts.push("Alt")
            if (e.modifiers & Qt.ShiftModifier) parts.push("Shift")
            parts.push(n)
            const i = kb.recording
            kb.recording = -1
            kb.patch(i, { x: parts.join(" + ") })
        }
        onActiveFocusChanged: if (!activeFocus) kb.recording = -1
    }

    Repeater {
        model: kb.list.length
        delegate: Item {
            id: row
            required property int index
            readonly property var b: (kb.list && kb.list[index]) ? kb.list[index] : ({ x: "", a: "launcher", c: "" })
            Layout.fillWidth: true
            Layout.leftMargin: 14; Layout.rightMargin: 14; Layout.topMargin: 6; Layout.bottomMargin: 6
            implicitHeight: col.implicitHeight
            height: col.implicitHeight

            ColumnLayout {
                id: col
                width: parent.width
                spacing: 8
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    HField {
                        Layout.preferredWidth: 210
                        placeholder: kb.recording === row.index ? "Press the keys…" : "e.g. Super + Space"
                        text: SettingsManager.comboOf(row.b)
                        onEdited: t => kb.patch(row.index, { x: t })
                    }
                    HButton {
                        minHeight: 30; icon: ""
                        primary: kb.recording === row.index
                        text: kb.recording === row.index ? "Listening" : "Record"
                        onClicked: { kb.recording = row.index; cap.forceActiveFocus() }
                    }
                    Item { Layout.fillWidth: true }
                    HButton { minHeight: 30; text: "\u2039"; onClicked: kb.cycle(row.index, -1) }
                    HText { text: kb.actionTitle(row.b.a); horizontalAlignment: Text.AlignHCenter; Layout.preferredWidth: 120; elide: Text.ElideRight }
                    HButton { minHeight: 30; text: "\u203A"; onClicked: kb.cycle(row.index, 1) }
                    HButton { minHeight: 30; icon: ""; onClicked: kb.remove(row.index) }
                }
                HField {
                    visible: row.b.a === "cmd"
                    Layout.fillWidth: true
                    placeholder: "Command to run, e.g. firefox"
                    text: row.b.c || ""
                    onEdited: t => kb.patch(row.index, { c: t })
                }
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        Layout.leftMargin: 14; Layout.rightMargin: 14; Layout.topMargin: 6; Layout.bottomMargin: 10
        spacing: 8
        HButton { text: "Add shortcut"; primary: true; onClicked: kb.add() }
        HButton { text: "Reset"; onClicked: kb.reset() }
        HText { Layout.fillWidth: true; dim: true; font.pixelSize: Theme.small; wrapMode: Text.WordWrap
                text: kb.linked ? "Applied to Hyprland automatically. These replace any older shortcut on the same keys." : "Enable Startup & shortcuts above to make these work." }
    }
}
