import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import qs.components
import qs.services
import qs.settings

// One notification. compact = true is the pop-up toast (auto-hides), false is the stack entry.
Rectangle {
    id: c
    required property var notif
    property bool toast: false

    readonly property string imgSrc: {
        const n = notif
        if (n.image && n.image !== "") return n.image.indexOf("/") === 0 ? "file://" + n.image : n.image
        const a = n.appIcon || ""
        if (a === "") return ""
        return a.indexOf("/") === 0 ? "file://" + a : Quickshell.iconPath(a, true)
    }
    readonly property bool critical: notif.urgency === NotificationUrgency.Critical

    implicitHeight: body.implicitHeight + 28
    radius: 22
    color: Theme.alpha(Theme.surfaceTop, toast ? 0.95 : 0.55)
    border.width: 1
    border.color: Theme.alpha(Theme.text, 0.14)

    // slide / fade in
    property bool shown: false
    Component.onCompleted: shown = true
    opacity: shown ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: Theme.normal } }
    transform: Translate { x: c.shown ? 0 : 36; Behavior on x { NumberAnimation { duration: Theme.normal; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve } } }

    HoverHandler { id: hov }
    Timer {
        interval: (c.notif.expireTimeout > 0 ? c.notif.expireTimeout : SettingsManager.notify.seconds) * 1000
        running: c.toast && !c.critical && !hov.hovered
        onTriggered: Notifs.hide(c.notif)
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            const acts = c.notif.actions
            for (let i = 0; i < acts.length; i++) if (acts[i].identifier === "default") { acts[i].invoke(); break }
            if (c.toast) Notifs.hide(c.notif)
        }
    }

    Rectangle {                                   // urgency tick
        visible: c.critical
        width: 3; radius: 1.5; color: Theme.danger
        x: 0; y: 16; height: parent.height - 32
    }

    Row {
        id: body
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
        spacing: 12

        Rectangle {
            width: 40; height: 40; radius: 14
            color: Theme.accentSoft
            clip: true
            Image {
                anchors.fill: parent; anchors.margins: c.notif.image !== "" ? 0 : 6
                source: c.imgSrc; visible: c.imgSrc !== ""
                fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(80, 80)
            }
            Icon { anchors.centerIn: parent; visible: c.imgSrc === ""; glyph: ""; size: 16; color: Theme.accent }
        }

        Column {
            width: parent.width - 40 - 12 - 28 - 12
            spacing: 3
            HText { text: c.notif.appName; dim: true; font.pixelSize: Theme.small - 1; width: parent.width; elide: Text.ElideRight }
            HText { text: c.notif.summary; font.weight: Font.DemiBold; width: parent.width; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight }
            HText {
                visible: c.notif.body !== ""
                text: c.notif.body; dim: true; font.pixelSize: Theme.small
                textFormat: Text.StyledText
                width: parent.width; wrapMode: Text.WordWrap; maximumLineCount: 4; elide: Text.ElideRight
            }
            Flow {
                width: parent.width; spacing: 6
                visible: c.notif.actions.length > 0
                Repeater {
                    model: c.notif.actions
                    delegate: HButton {
                        required property var modelData
                        visible: modelData.identifier !== "default"
                        text: modelData.text; minHeight: 28; padding: 10
                        onClicked: { modelData.invoke(); if (c.toast) Notifs.hide(c.notif) }
                    }
                }
            }
        }

        Item {
            width: 28; height: 28
            Rectangle { anchors.fill: parent; radius: 14; color: Theme.hoverFill; opacity: xma.containsMouse ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: Theme.fast } } }
            Icon { anchors.centerIn: parent; glyph: ""; size: 11; color: Theme.textDim }
            MouseArea { id: xma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: c.notif.dismiss() }
        }
    }
}
