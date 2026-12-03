import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pam
import qs.components
import qs.services
import qs.settings

// ext-session-lock lock screen. Wallpaper (blurred, slowly drifting), ambient palette lights,
// a choice of clock styles, greeting, avatar, pill password field (shakes on failure, fades out
// on success) and any desktop widgets you flagged for the lock screen.
// Trigger: `qs -c haze ipc call haze lock` (hook it to hypridle / loginctl lock-session).
Scope {
    id: scope
    readonly property var lk: SettingsManager.lock

    PamContext {
        id: pam
        config: scope.lk.pamConfig
        onPamMessage: { if (responseRequired) pam.respond(scope.pending) }
        onCompleted: result => {
            if (result === PamResult.Success) { scope.unlocking = true; unlockT.start() }
            else { scope.failed++; scope.busy = false; scope.shake() }
        }
    }
    property string avatarPath: ""
    Process {
        running: Ui.locked
        command: ["sh", "-c", 'f="$1"; [ -f "$f" ] && echo "$f"', "sh", SettingsManager.general.avatar || (Quickshell.env("HOME") + "/.face")]
        stdout: StdioCollector { onStreamFinished: scope.avatarPath = text.trim() }
    }
    property string pending: ""
    property bool busy: false
    property bool unlocking: false
    property int failed: 0
    signal shake()
    function reset() { busy = false; unlocking = false; pending = ""; failed = 0 }
    function submit(pw) { if (busy || unlocking || pw === "") return; pending = pw; busy = true; pam.start() }
    Timer { id: unlockT; interval: 380; onTriggered: { Ui.locked = false; scope.reset() } }

    WlSessionLock {
        locked: Ui.locked
        WlSessionLockSurface {
            id: surf
            color: Theme.surface

            Item {
                id: ui
                anchors.fill: parent
                property bool intro: false
                property string chosen: ""
                readonly property string bgPath: {
                    if (scope.lk.bgMode === "pick" && scope.lk.bgPath !== "") return scope.lk.bgPath
                    if (scope.lk.bgMode === "random" && chosen !== "") return chosen
                    return SettingsManager.general.wallpaper
                }
                Component.onCompleted: {
                    if (Wallpapers.files.length) chosen = Wallpapers.files[Math.floor(Math.random() * Wallpapers.files.length)]
                    pw.input.forceActiveFocus()
                    intro = true
                }
                property var hazeCtx: ({ x: 0, y: 0, w: surf.width, h: surf.height })

                // ---------- background ----------
                Item {
                    id: bgLayer
                    anchors.fill: parent
                    Image {
                        id: wp; anchors.fill: parent; visible: false
                        source: ui.bgPath ? "file://" + ui.bgPath : ""
                        fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(surf.width / 2, surf.height / 2)
                        asynchronous: true
                    }
                    MultiEffect { anchors.fill: parent; source: wp; visible: wp.status === Image.Ready
                                  blurEnabled: scope.lk.blur; blur: scope.lk.blurStrength; blurMax: 64 }
                    // slow Ken Burns drift
                    scale: 1.0
                    SequentialAnimation on scale {
                        running: scope.lk.kenBurns && Ui.locked; loops: Animation.Infinite
                        NumberAnimation { to: 1.09; duration: 32000; easing.type: Easing.InOutSine }
                        NumberAnimation { to: 1.0;  duration: 32000; easing.type: Easing.InOutSine }
                    }
                }
                Rectangle { anchors.fill: parent; color: Theme.lockFill }

                // ---------- foreground ----------
                Item {
                    id: fg
                    anchors.fill: parent
                    opacity: scope.unlocking ? 0 : (ui.intro ? 1 : 0)
                    scale: scope.unlocking ? 1.06 : 1
                    Behavior on opacity { NumberAnimation { duration: scope.unlocking ? 320 : 700; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve } }
                    Behavior on scale { NumberAnimation { duration: 380; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.flowOut } }

                    // lock-screen widgets
                    Repeater {
                        model: scope.lk.showWidgets ? SettingsManager.widgetIds.filter(k => SettingsManager.widgetCfg(k).lock === true) : []
                        delegate: LockWidget {
                            id: lw
                            required property string modelData
                            wid: modelData
                            Loader {
                                source: Qt.resolvedUrl("../widgets/gadgets/" + Gadgets.file(lw.cfg.type))
                                onLoaded: item.wid = lw.wid
                            }
                        }
                    }

                    Column {
                        id: stack
                        anchors.centerIn: parent
                        anchors.verticalCenterOffset: -50
                        spacing: 16
                        transform: Translate { y: ui.intro ? 0 : 30; Behavior on y { NumberAnimation { duration: 700; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve } } }

                        // clock
                        Item {
                            id: clockBox
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: clockLoader.item ? clockLoader.item.width * clockLoader.scale : 0
                            height: clockLoader.item ? clockLoader.item.height * clockLoader.scale : 0
                            Loader {
                                id: clockLoader
                                anchors.centerIn: parent
                                scale: scope.lk.clockStyle === "big" ? 1 : 1.7
                                source: scope.lk.clockStyle === "analog"  ? Qt.resolvedUrl("../widgets/gadgets/ClockAnalog.qml")
                                      : scope.lk.clockStyle === "flip"    ? Qt.resolvedUrl("../widgets/gadgets/ClockFlip.qml")
                                      : scope.lk.clockStyle === "minimal" ? Qt.resolvedUrl("../widgets/gadgets/ClockMinimal.qml")
                                      : Qt.resolvedUrl("LockClockBig.qml")
                            }
                        }

                        HText {
                            visible: scope.lk.showGreeting
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: greetText.hello + ", " + greetText.who
                            dim: true; font.pixelSize: Theme.large
                            QtObject {
                                id: greetText
                                readonly property int h: new Date().getHours()
                                readonly property string hello: h < 5 ? "Hey, night owl" : h < 12 ? "Good morning" : h < 18 ? "Good afternoon" : "Good evening"
                                readonly property string who: {
                                    const n = SettingsManager.general.userName !== "" ? SettingsManager.general.userName : (Quickshell.env("USER") || "")
                                    return n !== "" ? n.charAt(0).toUpperCase() + n.slice(1) : "friend"
                                }
                            }
                        }

                        // avatar with a breathing ring
                        Item {
                            visible: scope.lk.showAvatar && av.status === Image.Ready
                            width: 88; height: 88
                            anchors.horizontalCenter: parent.horizontalCenter
                            Rectangle {
                                id: ring
                                anchors.centerIn: parent; width: 88; height: 88; radius: 44
                                color: "transparent"; border.width: 2; border.color: Theme.accent
                                opacity: 0.5
                                SequentialAnimation on scale { loops: Animation.Infinite; running: Ui.locked
                                    NumberAnimation { to: 1.12; duration: 1800; easing.type: Easing.InOutSine }
                                    NumberAnimation { to: 1.0;  duration: 1800; easing.type: Easing.InOutSine } }
                                SequentialAnimation on opacity { loops: Animation.Infinite; running: Ui.locked
                                    NumberAnimation { to: 0.12; duration: 1800; easing.type: Easing.InOutSine }
                                    NumberAnimation { to: 0.55; duration: 1800; easing.type: Easing.InOutSine } }
                            }
                            Rectangle {
                                anchors.centerIn: parent; width: 76; height: 76; radius: 38; clip: true; color: Theme.surfaceTop
                                Image { id: av; anchors.fill: parent; fillMode: Image.PreserveAspectCrop; asynchronous: true
                                        source: scope.avatarPath !== "" ? "file://" + scope.avatarPath : "" }
                            }
                        }

                        // password pill
                        Item {
                            id: field; width: 280; height: 46; anchors.horizontalCenter: parent.horizontalCenter
                            Rectangle {                                 // soft glow while typing
                                anchors.fill: parent; anchors.margins: -6; radius: height / 2; color: "transparent"
                                border.width: 6; border.color: Theme.alpha(Theme.accent, pw.input.activeFocus ? 0.14 : 0)
                                Behavior on border.color { ColorAnimation { duration: 300 } }
                            }
                            HField {
                                id: pw; anchors.fill: parent; password: true; icon: ""
                                placeholder: scope.busy ? "Checking…" : "Enter password"
                                enabled: !scope.busy && !scope.unlocking
                                onAccepted: t => { scope.submit(t); text = "" }
                                border.color: scope.failed > 0 ? Theme.danger : (input.activeFocus ? Theme.accent : Theme.border)
                            }
                            SequentialAnimation {
                                id: shaker
                                NumberAnimation { target: field; property: "x"; to: -14; duration: 50 }
                                NumberAnimation { target: field; property: "x"; to: 14; duration: 80 }
                                NumberAnimation { target: field; property: "x"; to: -8; duration: 70 }
                                NumberAnimation { target: field; property: "x"; to: 0; duration: 60 }
                            }
                            Connections { target: scope; function onShake() { shaker.restart(); pw.input.forceActiveFocus() } }
                        }
                        HText { anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: Theme.small
                                color: Theme.danger; text: scope.failed > 0 ? "Wrong password, try again" : " " }
                    }
                }
            }
        }
    }
}
