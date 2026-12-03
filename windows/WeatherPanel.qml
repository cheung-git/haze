import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.components
import qs.services
import qs.settings

// Weather popover: a big clock ringed by an "orbit" of hourly forecast bubbles (every 3 h),
// condition gauges and a 7-day outlook. Data: services/Weather.qml (Open-Meteo, no key).
OverlayCard {
    id: win
    cardWidth: 980
    cardHeight: 560
    ns: "haze-weather"
    onDismissed: Ui.close()

    SystemClock { id: clock; precision: SystemClock.Seconds }

    RowLayout {
        anchors.fill: parent
        anchors.margins: 22
        spacing: 20

        // ------------------------- orbit -------------------------
        Item {
            id: orbit
            Layout.fillWidth: true
            Layout.fillHeight: true
            readonly property real rx: width / 2 - 70
            readonly property real ry: height / 2 - 52

            Canvas {
                id: orbitCanvas
                anchors.fill: parent
                onWidthChanged: requestPaint()
                onHeightChanged: requestPaint()
                Connections { target: Theme; function onAccentChanged() { orbitCanvas.requestPaint() } }
                onPaint: {
                    const ctx = getContext("2d"); ctx.reset()
                    ctx.setLineDash([3, 9]); ctx.lineWidth = 1.5
                    ctx.strokeStyle = Theme.alpha(Theme.accent, 0.35)
                    ctx.beginPath()
                    ctx.ellipse(width / 2 - orbit.rx, height / 2 - orbit.ry, orbit.rx * 2, orbit.ry * 2)
                    ctx.stroke()
                }
            }

            // centre: time, date, now
            Column {
                anchors.centerIn: parent
                spacing: 4
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    HText { text: Qt.formatTime(clock.date, SettingsManager.general.use24h ? "HH:mm" : "h:mm"); font.pixelSize: Theme.huge + 10
                            font.weight: Font.Bold; mono: true }
                    HText { text: Qt.formatTime(clock.date, "ss"); mono: true; font.pixelSize: Theme.large
                            topPadding: 18; color: Theme.accent }
                }
                HText { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDate(clock.date, "dddd, d MMMM"); dim: true }
                Item { width: 1; height: 8 }
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 10
                    Icon { glyph: Weather.icon; size: 26; color: Theme.accent3 }
                    HText { text: Math.round(Weather.temp) + Weather.unit; font.pixelSize: Theme.large + 4; font.weight: Font.DemiBold; mono: true }
                }
                HText { anchors.horizontalCenter: parent.horizontalCenter; text: Weather.desc + "  ·  " + SettingsManager.weather.city; dim: true; font.pixelSize: Theme.small }
            }

            // hourly bubbles
            Repeater {
                model: Weather.hourly.length >= 22 ? 8 : 0
                delegate: Item {
                    id: node
                    required property int index
                    readonly property var h: Weather.hourly[index * 3]
                    readonly property real ang: -Math.PI / 2 + index * Math.PI / 4
                    width: 62; height: 76
                    x: orbit.width / 2 + orbit.rx * Math.cos(ang) - width / 2
                    y: orbit.height / 2 + orbit.ry * Math.sin(ang) - height / 2
                    opacity: 0
                    Component.onCompleted: appear.start()
                    SequentialAnimation {
                        id: appear
                        PauseAnimation { duration: node.index * 45 }
                        NumberAnimation { target: node; property: "opacity"; to: 1; duration: Theme.normal }
                    }
                    Rectangle {
                        anchors.fill: parent
                        radius: 22
                        color: node.index === 0 ? Theme.accentSoft : Theme.alpha(Theme.surfaceTop, 0.75)
                        border.width: Theme.borderPx; border.color: node.index === 0 ? Theme.borderStrong : Theme.border
                        scale: nma.containsMouse ? 1.1 : 1
                        Behavior on scale { NumberAnimation { duration: Theme.fast; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.flowIn } }
                        Column {
                            anchors.centerIn: parent
                            spacing: 3
                            HText { anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: Theme.small - 2; dim: true
                                    text: node.index === 0 ? "now" : Qt.formatTime(node.h.time, "HH:mm") }
                            Icon { anchors.horizontalCenter: parent.horizontalCenter; glyph: Weather.iconFor(node.h.code, true); size: 18; color: Theme.accent3 }
                            HText { anchors.horizontalCenter: parent.horizontalCenter; text: Math.round(node.h.temp) + "°"; mono: true; font.pixelSize: Theme.small }
                        }
                        MouseArea { id: nma; anchors.fill: parent; hoverEnabled: true }
                    }
                }
            }
        }

        Rectangle { Layout.fillHeight: true; width: 1; color: Theme.border }

        // ------------------------- right column -------------------------
        ColumnLayout {
            Layout.preferredWidth: 290; Layout.maximumWidth: 290; Layout.fillWidth: false
            Layout.fillHeight: true
            spacing: 16

            RowLayout {
                Layout.fillWidth: true
                HText { text: SettingsManager.weather.city; font.pixelSize: Theme.large; font.weight: Font.DemiBold; Layout.fillWidth: true }
                HButton { icon: ""; onClicked: Weather.refresh(); minHeight: 30; padding: 10 }
            }

            Row {
                Layout.alignment: Qt.AlignHCenter
                spacing: 14
                RingGauge { value: Math.min(1, Weather.wind / (Weather.metric ? 20 : 45)); text: Math.round(Weather.wind); caption: Weather.metric ? "M/S" : "MPH"; color: Theme.accent }
                RingGauge { value: Weather.humidity / 100; text: Math.round(Weather.humidity) + "%"; caption: "HUMID"; color: Theme.accent2 }
                RingGauge { value: Weather.rainChance / 100; text: Math.round(Weather.rainChance) + "%"; caption: "RAIN"; color: Theme.accent3 }
                RingGauge { value: Math.max(0, Math.min(1, (Weather.feels + 10) / 50)); text: Math.round(Weather.feels) + "°"; caption: "FEELS"; color: Theme.accent }
            }

            HText { text: "NEXT 7 DAYS"; dim: true; font.pixelSize: Theme.small - 1; font.letterSpacing: 1.6; font.weight: Font.DemiBold }

            Repeater {
                model: Weather.daily
                delegate: Item {
                    id: day
                    required property var modelData
                    required property int index
                    Layout.fillWidth: true
                    implicitHeight: 38
                    readonly property real lo: Math.min(...Weather.daily.map(d => d.min))
                    readonly property real hi: Math.max(...Weather.daily.map(d => d.max))
                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 10
                        HText { width: 40; text: index === 0 ? "Today" : Qt.formatDate(day.modelData.date, "ddd"); font.pixelSize: Theme.small + 1 }
                        Icon { glyph: Weather.iconFor(day.modelData.code, true); size: 16; color: Theme.accent3; width: 22 }
                        HText { width: 30; text: Math.round(day.modelData.min) + "°"; dim: true; mono: true; font.pixelSize: Theme.small; horizontalAlignment: Text.AlignRight }
                        Item {
                            width: 80; height: 6; anchors.verticalCenter: parent.verticalCenter
                            Rectangle { anchors.fill: parent; radius: 3; color: Theme.surfaceTop }
                            Rectangle {
                                radius: 3; height: 6
                                x: (day.modelData.min - day.lo) / Math.max(1, day.hi - day.lo) * parent.width
                                width: Math.max(8, (day.modelData.max - day.modelData.min) / Math.max(1, day.hi - day.lo) * parent.width)
                                gradient: Gradient { orientation: Gradient.Horizontal
                                    GradientStop { position: 0; color: Theme.accent2 }
                                    GradientStop { position: 1; color: Theme.accent3 } }
                            }
                        }
                        HText { width: 30; text: Math.round(day.modelData.max) + "°"; mono: true; font.pixelSize: Theme.small }
                    }
                }
            }
            Item { Layout.fillHeight: true }
        }
    }
}
