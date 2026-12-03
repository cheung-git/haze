import QtQuick
import qs.services
import qs.settings

// Base for desktop gadgets: a frosted card that knows its own saved config.
//   Gadget { implicitWidth: 200; implicitHeight: 120; ...content... }
// `wid` is filled in by the desktop; use save({...}) to persist per-instance state.
GlassCard {
    id: g
    property string wid: ""
    property var previewCfg: ({})                      // settings preview supplies options here
    readonly property bool preview: wid === ""
    readonly property var cfg: preview ? previewCfg : (SettingsManager.desktop.widgets[wid] || ({}))
    property bool onLock: false                        // set when shown on the lock screen (no wallpaper blur there)
    Component.onCompleted: { let p = parent; while (p) { if (p.lockMode === true) { onLock = true; break } p = p.parent } }
    glass: !preview && !onLock
    function save(patch) { if (wid !== "") SettingsManager.setWidgetCfg(wid, patch) }
    function pad(n) { return (n < 10 ? "0" : "") + n }
}
