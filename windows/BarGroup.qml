import QtQuick
import qs.components
import qs.services
import qs.settings

// A horizontal run of bar modules.
//   pills: true  -> every module gets its own floating pill (Island mode)
//   pills: false -> modules sit "plain" on a shared background (Notch / Attached modes)
Row {
    id: g
    property var ids: []
    property bool pills: true

    spacing: pills ? SettingsManager.bar.spacing : 10

    readonly property var files: ({
        launcher:   "LauncherButton",
        workspaces: "Workspaces",
        media:      "MediaInfo",
        clock:      "ClockInfo",
        timers:     "ActiveTimers",
        weather:    "WeatherInfo",
        cava:       "CavaInfo",
        status:     "StatusIcons"
    })

    Repeater {
        model: g.ids
        delegate: PillWidget {
            id: pill
            required property string modelData
            readonly property bool ready: mod.status === Loader.Ready
            readonly property bool wanted: ready && mod.item.wanted

            visible: wanted
            plain: !g.pills
            interactive: ready && mod.item.clickable
            padding: g.pills ? 14 : 6
            onClicked: if (ready && mod.item.activate) { Ui.originFrom(pill); mod.item.activate() }

            // fade/slide in when a module becomes available (e.g. music starts)
            opacity: wanted ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.normal } }

            Loader {
                id: mod
                source: g.files[pill.modelData]
                        ? Qt.resolvedUrl("../widgets/" + g.files[pill.modelData] + ".qml") : ""
            }
        }
    }
}
