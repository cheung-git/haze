import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.components
import qs.services
import qs.settings

// Month view + day agenda + task checklist. Data comes from services/Store.qml
// (~/.local/share/haze/data.json), so it is yours to sync/back up.
OverlayCard {
    id: win
    cardWidth: 900
    cardHeight: 580
    ns: "haze-calendar"
    onDismissed: Ui.close()

    property date today: new Date()
    property date view: new Date(today.getFullYear(), today.getMonth(), 1)
    property date selected: today

    onOpenChanged: if (open) { today = new Date(); view = new Date(today.getFullYear(), today.getMonth(), 1); selected = today }

    function sameDay(a, b) { return a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate() }
    function shiftMonth(d) { view = new Date(view.getFullYear(), view.getMonth() + d, 1) }
    function cellDate(i) {
        const offset = (view.getDay() + 6) % 7                 // Monday first
        return new Date(view.getFullYear(), view.getMonth(), 1 - offset + i)
    }
    readonly property var nextUp: {
        const now = Store.key(new Date()) + " " + Qt.formatTime(new Date(), "HH:mm")
        const all = Store.events.filter(e => (e.date + " " + e.start) >= now)
                         .sort((a, b) => (a.date + a.start).localeCompare(b.date + b.start))
        return all.length ? all[0] : null
    }

    RowLayout {
        anchors.fill: parent
        anchors.margins: 22
        spacing: 22

        // ---------------- left: month ----------------
        ColumnLayout {
            Layout.preferredWidth: 340; Layout.maximumWidth: 340; Layout.fillWidth: false
            Layout.fillHeight: true
            spacing: 12

            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Icon { glyph: ""; size: 18; color: Theme.accent }
                HText { text: Qt.formatDate(win.view, "MMMM yyyy"); font.pixelSize: Theme.large; font.weight: Font.DemiBold; Layout.fillWidth: true }
                HButton { icon: ""; onClicked: win.shiftMonth(-1); minHeight: 30; padding: 10 }
                HButton { icon: ""; onClicked: win.shiftMonth(1);  minHeight: 30; padding: 10 }
            }
            HButton {
                text: "Today"; Layout.fillWidth: true
                onClicked: { win.today = new Date(); win.view = new Date(win.today.getFullYear(), win.today.getMonth(), 1); win.selected = win.today }
            }

            // weekday header
            Row {
                Layout.fillWidth: true
                Repeater {
                    model: ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
                    delegate: HText { required property string modelData; width: 340 / 7; text: modelData; dim: true
                                      horizontalAlignment: Text.AlignHCenter; font.pixelSize: Theme.small }
                }
            }
            Grid {
                columns: 7
                Layout.fillWidth: true
                Repeater {
                    model: 42
                    delegate: Item {
                        id: cell
                        required property int index
                        readonly property date d: win.cellDate(index)
                        readonly property bool inMonth: d.getMonth() === win.view.getMonth()
                        readonly property bool isToday: win.sameDay(d, win.today)
                        readonly property bool isSel: win.sameDay(d, win.selected)
                        readonly property int n: Store.countOn(d)
                        width: 340 / 7; height: 44

                        Rectangle {
                            anchors.centerIn: parent
                            width: 36; height: 36; radius: Theme.radius(36)
                            color: cell.isToday ? Theme.accent : cell.isSel ? Theme.accentSoft : (ma.containsMouse ? Theme.hoverFill : "transparent")
                            border.width: cell.isSel && !cell.isToday ? 1 : 0
                            border.color: Theme.borderStrong
                            scale: ma.pressed ? 0.9 : 1
                            Behavior on scale { NumberAnimation { duration: 90 } }
                            Behavior on color { ColorAnimation { duration: Theme.fast } }
                            HText {
                                anchors.centerIn: parent; anchors.verticalCenterOffset: -2
                                text: cell.d.getDate()
                                color: cell.isToday ? Theme.accentText : cell.inMonth ? Theme.text : Theme.alpha(Theme.textDim, 0.5)
                            }
                            Row {
                                anchors.horizontalCenter: parent.horizontalCenter
                                anchors.bottom: parent.bottom; anchors.bottomMargin: 4
                                spacing: 2
                                Repeater {
                                    model: Math.min(3, cell.n)
                                    Rectangle { width: 4; height: 4; radius: 2; color: cell.isToday ? Theme.accentText : Theme.accent2 }
                                }
                            }
                        }
                        MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: { win.selected = cell.d; if (!cell.inMonth) win.view = new Date(cell.d.getFullYear(), cell.d.getMonth(), 1) } }
                    }
                }
            }

            Item { Layout.fillHeight: true }

            // next up
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 70
                radius: 20
                color: Theme.alpha(Theme.surfaceTop, 0.7)
                border.width: Theme.borderPx; border.color: Theme.border
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left; anchors.leftMargin: 18
                    spacing: 3
                    HText { text: "Next up"; color: Theme.accent; font.pixelSize: Theme.small; font.weight: Font.DemiBold }
                    HText { text: win.nextUp ? win.nextUp.title : "Nothing coming up"; font.weight: Font.Medium }
                    HText { visible: win.nextUp !== null; dim: true; font.pixelSize: Theme.small
                            text: win.nextUp ? win.nextUp.date + "  " + win.nextUp.start : "" }
                }
            }
        }

        Rectangle { Layout.fillHeight: true; width: 1; color: Theme.border }

        // ---------------- right: agenda + tasks ----------------
        Flickable {
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentHeight: agenda.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            ColumnLayout {
                id: agenda
                width: parent.width
                spacing: 12

                HText { text: Qt.formatDate(win.selected, "dddd d MMMM"); font.pixelSize: Theme.large; font.weight: Font.DemiBold }
                HText { dim: true; font.pixelSize: Theme.small
                        text: Store.countOn(win.selected) + (Store.countOn(win.selected) === 1 ? " event" : " events") }

                Repeater {
                    model: Store.eventsOn(win.selected)
                    delegate: Rectangle {
                        id: evc
                        required property var modelData
                        Layout.fillWidth: true
                        implicitHeight: evCol.implicitHeight + 24
                        radius: 18
                        color: Theme.alpha(Theme.surfaceTop, 0.7)
                        border.width: Theme.borderPx; border.color: Theme.border
                        Rectangle { width: 3; radius: 1.5; color: Theme.accent; x: 0; y: 14; height: parent.height - 28 }
                        Row {
                            anchors.fill: parent; anchors.margins: 14; anchors.leftMargin: 18; spacing: 14
                            HText { text: evc.modelData.start; mono: true; dim: true }
                            Column {
                                id: evCol
                                width: parent.width - 120
                                spacing: 4
                                HText { text: evc.modelData.title; font.weight: Font.DemiBold; width: parent.width; elide: Text.ElideRight }
                                HText { visible: text !== ""; text: evc.modelData.note || ""; dim: true; font.pixelSize: Theme.small; width: parent.width; wrapMode: Text.WordWrap }
                            }
                            Icon { glyph: ""; size: 12; color: Theme.textDim
                                   MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor
                                               onClicked: Store.removeEvent(evc.modelData.id) } }
                        }
                    }
                }

                // add event
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    HField { id: evTitle; Layout.fillWidth: true; placeholder: "New event…"; icon: ""
                             onAccepted: addEv.clicked() }
                    HField { id: evStart; Layout.preferredWidth: 80; placeholder: "09:00"; text: "09:00" }
                    HButton {
                        id: addEv; text: "Add"; primary: true
                        onClicked: {
                            if (evTitle.text.trim() === "") return
                            Store.addEvent({ title: evTitle.text.trim(), date: Store.key(win.selected),
                                             start: /^\d{1,2}:\d{2}$/.test(evStart.text) ? evStart.text.padStart(5, "0") : "09:00", end: "" })
                            evTitle.text = ""
                        }
                    }
                }

                Rectangle { Layout.fillWidth: true; height: 1; color: Theme.border }

                HText { text: "Tasks"; font.pixelSize: Theme.large - 2; font.weight: Font.DemiBold }
                Repeater {
                    model: Store.tasks
                    delegate: Item {
                        id: tk
                        required property var modelData
                        Layout.fillWidth: true
                        implicitHeight: 34
                        Row {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 12
                            Rectangle {
                                width: 20; height: 20; radius: 10
                                color: tk.modelData.done ? Theme.accent : "transparent"
                                border.width: 2; border.color: tk.modelData.done ? Theme.accent : Theme.textDim
                                Behavior on color { ColorAnimation { duration: Theme.fast } }
                                Icon { anchors.centerIn: parent; glyph: ""; size: 10; color: Theme.accentText
                                       opacity: tk.modelData.done ? 1 : 0; Behavior on opacity { NumberAnimation { duration: Theme.fast } } }
                            }
                            HText { text: tk.modelData.title; dim: tk.modelData.done; font.strikeout: tk.modelData.done }
                        }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                                    onClicked: m => m.button === Qt.RightButton ? Store.removeTask(tk.modelData.id) : Store.toggleTask(tk.modelData.id) }
                    }
                }
                HField { Layout.fillWidth: true; placeholder: "Add a task…  (right-click a task to delete)"; icon: ""
                         onAccepted: t => { Store.addTask(t); text = "" } }
            }
        }
    }
}
