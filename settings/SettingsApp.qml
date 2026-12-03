import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.components
import qs.services
import qs.settings

// The "Desktop builder": every option in Haze lives here, applied live and saved to
// ~/.config/haze/settings.json by SettingsManager. No config file ever needs hand-editing.
OverlayCard {
    id: win
    ns: "haze-settings"; scrim: 0.45
    onDismissed: Ui.close()

    readonly property var pA: SettingsManager.appearance
    readonly property var pB: SettingsManager.bar
    readonly property var pD: SettingsManager.desktop
    readonly property var pM: SettingsManager.anim
    readonly property var pC: SettingsManager.cava
    readonly property var pG: SettingsManager.general
    readonly property var pX: SettingsManager.corners
    readonly property var pL: SettingsManager.lock

    property int page: 0
    // sidebar: section headers + pages (n = page id)
    readonly property var pages: [
        { head: "PERSONAL" }, { n: 0, t: "General", g: "\uf013" },
        { head: "LOOK" }, { n: 7, t: "Wallpaper", g: "\uf03e" }, { n: 9, t: "Lock screen", g: "\uf023" }, { n: 1, t: "Appearance", g: "\uf1fc" }, { n: 4, t: "Motion", g: "\uf0e7" },
        { head: "DESKTOP" }, { n: 3, t: "Widgets", g: "\uf009" }, { n: 2, t: "Bar", g: "\uf0c9" }, { n: 6, t: "Hot corners", g: "\uf245" },
        { head: "SYSTEM" }, { n: 8, t: "Notifications", g: "\uf0f3" }, { n: 5, t: "Visualizer", g: "\uf001" }
    ]
    readonly property var info: ({
        0: { t: "General",       b: "Your name, weather, shortcuts and startup." },
        7: { t: "Wallpaper",     b: "Pick a picture, add your own, or let Haze rotate them." },
        9: { t: "Lock screen",   b: "Background, clock style, animations and widgets for the lock screen." },
        1: { t: "Appearance",    b: "Opacity, blur, borders, corner shape, colours and fonts." },
        4: { t: "Motion",        b: "Animation speed and feel." },
        3: { t: "Widgets",       b: "Clocks, timers, weather and more: add them, preview them, arrange them." },
        2: { t: "Bar",           b: "Choose the bar style and where each module goes." },
        6: { t: "Hot corners",   b: "Hover a screen corner to open something." },
        8: { t: "Notifications", b: "Pop-ups, quiet mode and how long they stay." },
        5: { t: "Visualizer",    b: "The Cava audio visualizer (add it as a widget, or put it in the bar)." }
    })
    function pct(v) { return Math.round(v * 100) + " %" }

    // ---- add a wallpaper (native file dialog, copied into the collection) ----
    property string addStatus: ""
    Process {
        id: adder
        command: ["sh", "-c", 'd="$1"; mkdir -p "$d"; '
            + 'if command -v zenity >/dev/null; then sel=$(zenity --file-selection --multiple --separator="|" --title="Add wallpaper" --file-filter="Images | *.jpg *.jpeg *.png *.webp"); '
            + 'elif command -v kdialog >/dev/null; then sel=$(kdialog --getopenfilename "$HOME" "image/*" --multiple --separate-output | tr "\\n" "|"); '
            + 'else xdg-open "$d"; echo NODIALOG; exit 0; fi; '
            + 'echo "$sel" | tr "|" "\\n" | while IFS= read -r f; do [ -f "$f" ] && cp -n "$f" "$d"/ && echo "$d/$(basename "$f")"; done',
            "sh", win.wallDir]
        stdout: StdioCollector { onStreamFinished: {
            const t = text.trim()
            if (t === "NODIALOG") { win.addStatus = "No file dialog found. Opened the folder: drop images in it. (sudo dnf install zenity adds a picker.)"; scan.running = true; return }
            const l = t === "" ? [] : t.split("\n")
            if (l.length) { win.pG.wallpaper = l[l.length - 1]; win.addStatus = "Added " + l.length + " wallpaper" + (l.length > 1 ? "s" : "") + "." }
            scan.running = true
        } }
    }

    // ---- wallpaper folder scan ----
    property var wallpapers: []
    readonly property string wallDir: win.pG.wallpaperDir || Quickshell.env("HOME") + "/.local/share/haze/wallpapers"
    Process {
        id: scan
        command: ["sh", "-c", "mkdir -p \"$1\"; cp -n \"$2\"/* \"$1\"/ 2>/dev/null; find \"$1\" -maxdepth 2 -type f \\( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \\) | sort | head -200",
                  "sh", win.wallDir, Quickshell.shellPath("wallpapers")]
        stdout: StdioCollector { onStreamFinished: {
            win.wallpapers = text.trim() === "" ? [] : text.trim().split("\n")
            if (win.pG.wallpaper === "" && win.wallpapers.length) win.pG.wallpaper = win.wallpapers[Math.floor(Math.random() * win.wallpapers.length)]
        } }
    }
    onOpenChanged: { if (open) { if (Ui.settingsPageReq >= 0) { page = Ui.settingsPageReq; Ui.settingsPageReq = -1 } hypr("status"); Terminal.hook("status"); if (page === 7 || page === 9) scan.running = true } else { Ui.settingsQuery = ""; sf.text = "" } }

    // ---- Hyprland autostart + shortcuts (scripts/hypr-integrate.sh) ----
    property string hyprState: "off"
    Process {
        id: hyprProc
        stdout: StdioCollector { onStreamFinished: win.hyprState = text.trim() }
    }
    function hypr(mode, binds) { hyprProc.command = ["sh", Quickshell.shellPath("scripts/hypr-integrate.sh"), mode, binds || ""]; hyprProc.running = true }

    // ---- module placement helper ----
    function placeOf(id) { return pB.left.indexOf(id) >= 0 ? "left" : pB.center.indexOf(id) >= 0 ? "center" : pB.right.indexOf(id) >= 0 ? "right" : "off" }
    function place(id, where) {
        const f = l => l.filter(x => x !== id)
        const l = f(pB.left), c = f(pB.center), r = f(pB.right)
        if (where === "left") l.push(id); else if (where === "center") c.push(id); else if (where === "right") r.push(id)
        pB.left = l; pB.center = c; pB.right = r
    }

    // card geometry adapts to small screens
    cardWidth: Math.min(1060, (screen ? screen.width : 1280) - 80)
    cardHeight: Math.min(700, (screen ? screen.height : 800) - 80)



    // ---------------- sidebar ----------------
    Rectangle {
        id: side
        anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
        width: 220
        color: Theme.alpha(Theme.surfaceHi, 0.6)
        topLeftRadius: 24; bottomLeftRadius: 24

        Flickable {
            id: sideFlick
            anchors { left: parent.left; right: parent.right; top: parent.top; bottom: doneBtn.top; margins: 16; bottomMargin: 12 }
            clip: true
            contentWidth: width
            contentHeight: sideCol.height + 8
            boundsBehavior: Flickable.StopAtBounds
        Column {
            id: sideCol
            width: sideFlick.width
            spacing: 4
            HText { text: "Haze"; font.pixelSize: Theme.large + 6; font.weight: Font.DemiBold; color: Theme.accent; leftPadding: 8; topPadding: 6 }
            HText { text: "Desktop builder"; dim: true; font.pixelSize: Theme.small; leftPadding: 8; bottomPadding: 16 }
            Repeater {
                model: win.pages
                delegate: Item {
                    id: srow
                    required property var modelData
                    readonly property bool isHead: modelData.head !== undefined
                    readonly property bool sel: !isHead && win.page === modelData.n
                    width: parent.width
                    height: isHead ? 30 : 40
                    HText { visible: srow.isHead; text: srow.modelData.head || ""; dim: true; font.pixelSize: Theme.small - 2
                            font.letterSpacing: 1.8; font.weight: Font.DemiBold; leftPadding: 10; anchors.bottom: parent.bottom; anchors.bottomMargin: 4 }
                    Rectangle {
                        visible: !srow.isHead
                        anchors.fill: parent; radius: 20
                        color: srow.sel ? Theme.accentSoft : (sma.containsMouse ? Theme.hoverFill : "transparent")
                        Behavior on color { ColorAnimation { duration: Theme.fast } }
                        Row {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left; anchors.leftMargin: 16
                            spacing: 12
                            Icon { glyph: srow.modelData.g || ""; size: 14; width: 20; color: srow.sel ? Theme.accentSoftText : Theme.textDim }
                            HText { text: srow.modelData.t || ""; color: srow.sel ? Theme.accentSoftText : Theme.text
                                    font.weight: srow.sel ? Font.DemiBold : Font.Normal }
                        }
                        MouseArea { id: sma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: { Ui.settingsQuery = ""; sf.text = ""; win.page = srow.modelData.n; if (srow.modelData.n === 7 || srow.modelData.n === 9) scan.running = true } }
                    }
                }
            }
        }
        }
        HButton {
            id: doneBtn
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 16 }
            text: "Done"; primary: true; minHeight: 40
            onClicked: Ui.close()
        }
    }

    // ---------------- content ----------------
    Item {
        anchors { left: side.right; right: parent.right; top: parent.top; bottom: parent.bottom }

        Column {
            id: title
            anchors { left: parent.left; right: sf.left; top: parent.top; margins: 28; topMargin: 24; rightMargin: 16 }
            spacing: 2
            HText { text: Ui.settingsQuery !== "" ? "Search results" : win.info[win.page].t; font.pixelSize: Theme.large + 8; font.weight: Font.DemiBold }
            HText { text: Ui.settingsQuery !== "" ? "Matches from every page." : win.info[win.page].b; dim: true }
        }
        HField {
            id: sf
            anchors { right: parent.right; top: parent.top; rightMargin: 28; topMargin: 26 }
            width: 220
            placeholder: "Search settings…"; icon: "\uf002"
            onEdited: t => Ui.settingsQuery = t.trim().toLowerCase()
        }

        Flickable {
            id: flick
            anchors { left: parent.left; right: parent.right; top: title.bottom; bottom: parent.bottom; margins: 28; topMargin: 18 }
            clip: true
            contentWidth: width
            contentHeight: stack.height + 24
            boundsBehavior: Flickable.StopAtBounds
            Connections { target: win; function onPageChanged() { flick.contentY = 0 } }
            Connections { target: Ui; function onSettingsQueryChanged() { flick.contentY = 0 } }

            Column {
                id: stack
                width: flick.width
                readonly property var pageList: [p0, p1, p2, p3, p4, p5, p6, p7, p8, p9]

                component Page: ColumnLayout {
                    required property int n
                    property int current: 0
                    width: parent.width
                    spacing: 18
                    visible: current === n || Ui.settingsQuery !== ""
                }

                // ===== General =====
                Page { id: p0; n: 0; current: win.page
                    SettingsGroup { title: "Startup & shortcuts"
                        SettingRow {
                            label: win.hyprState === "nohypr" ? "Hyprland config not found" : "Start Haze with Hyprland + add shortcuts"
                            description: "Autostarts Haze and registers the shortcuts below. Your config is backed up first."
                            visible: true
                            HButton { visible: win.hyprState !== "nohypr"; primary: win.hyprState !== "on"
                                      text: win.hyprState === "on" ? "Remove" : "Enable"
                                      onClicked: win.hypr(win.hyprState === "on" ? "off" : "on", SettingsManager.bindsText()) }
                        }
                    }
                    SettingsGroup { title: "AUTO-SLEEP"
                    SettingRow { label: "Sleep when idle"; description: "After no keyboard or mouse activity, lock the screen and suspend, so the PC is never left on. Paused by Keep awake and by fullscreen video."
                        Toggle { checked: SettingsManager.power.idleEnabled; onToggled: v => SettingsManager.power.idleEnabled = v } }
                    SettingRow { label: "After"; valueText: SettingsManager.power.idleMinutes + " min"
                        Segmented { options: [{label:"5",value:5},{label:"10",value:10},{label:"15",value:15},{label:"30",value:30},{label:"60",value:60},{label:"120",value:120}]
                                    current: SettingsManager.power.idleMinutes; onPicked: v => SettingsManager.power.idleMinutes = v } }
                    }
                    KeyBinds { id: keyBinds; linked: win.hyprState === "on"; onApply: t => win.hypr("binds", t) }
                    SettingsGroup { title: "IDENTITY"
                    SettingRow { label: "Name"; description: "Shown in the greeting. Empty = your login name."
                        HField { width: 220; text: win.pG.userName; onEdited: t => win.pG.userName = t } }
                    SettingRow { label: "Tagline by time"; description: "\"Up late?\" after midnight, \"Winding down?\" in the evening, and so on."
                        Toggle { checked: win.pG.autoTagline; onToggled: v => win.pG.autoTagline = v } }
                    SettingRow { label: "Custom tagline"; description: "Used when the toggle above is off."
                        HField { width: 220; text: win.pG.tagline; onEdited: t => win.pG.tagline = t } }
                    SettingRow { label: "24-hour clock"; Toggle { checked: win.pG.use24h; onToggled: v => win.pG.use24h = v } }
                    }
                    SettingsGroup { title: "WEATHER"
                    SettingRow { label: "Show weather"; Toggle { checked: SettingsManager.weather.enabled; onToggled: v => SettingsManager.weather.enabled = v } }
                    SettingRow { label: "City"; description: "Press Enter to look it up."
                        HField { width: 220; text: SettingsManager.weather.city; onAccepted: t => Weather.lookup(t) } }
                    SettingRow { label: "Units"; Segmented { options: [{label:"Metric",value:"metric"},{label:"Imperial",value:"imperial"}]
                        current: SettingsManager.weather.units; onPicked: v => SettingsManager.weather.units = v } }
                    }
                }

                // ===== Appearance =====
                Page { id: p1; n: 1; current: win.page
                    SettingsGroup { title: "TERMINALS"
                    SettingRow { label: "Match terminals to the palette"; description: "Every open terminal changes colour with your wallpaper. Works with kitty, alacritty, foot, ghostty, wezterm, gnome-terminal and most others."
                        Toggle { checked: SettingsManager.terminal.enabled; onToggled: v => SettingsManager.terminal.enabled = v } }
                    SettingRow { label: "Colour new terminals too"; description: "Adds one marked line to your .bashrc / .zshrc / fish config. Removable here."
                        HButton { text: Terminal.hookState === "on" ? "Remove" : "Enable"; primary: Terminal.hookState !== "on"
                                  onClicked: Terminal.setHook(Terminal.hookState !== "on") } }
                    SettingRow { label: "Prompt"; description: "Your name and a symbol in the palette colours. Open a new terminal to see it."
                        Toggle { checked: SettingsManager.terminal.promptEnabled; onToggled: v => SettingsManager.terminal.promptEnabled = v } }
                    SettingRow { label: "Prompt style"; visible: SettingsManager.terminal.promptEnabled
                        Segmented { options: [{label:"name path",value:"user"},{label:"name@host path",value:"userhost"}]
                                    current: SettingsManager.terminal.promptStyle; onPicked: v => SettingsManager.terminal.promptStyle = v } }
                    SettingRow { label: "Symbol"; visible: SettingsManager.terminal.promptEnabled
                        Segmented { options: [{label:"\u203a",value:"\u203a"},{label:"$",value:"$"},{label:"\u276f",value:"\u276f"},{label:"\u03bb",value:"\u03bb"}]
                                    current: SettingsManager.terminal.promptSymbol; onPicked: v => SettingsManager.terminal.promptSymbol = v } }
                    SettingRow { label: "Name shown"; description: "Leave empty to use your login name."; visible: SettingsManager.terminal.promptEnabled
                        HField { width: 180; placeholder: "login name"; text: SettingsManager.terminal.promptName; onEdited: t => SettingsManager.terminal.promptName = t } }
                    SettingRow { label: "Apply now"; description: "Colour files for kitty, alacritty, foot and ghostty are in ~/.config/haze/terminal."
                        HButton { text: "Re-apply"; onClicked: Terminal.apply() } }
                    }
                    SettingsGroup { title: "OPACITY"
                    SettingRow { label: "Bar"; valueText: win.pct(win.pA.barOpacity); HSlider { value: win.pA.barOpacity; onMoved: v => win.pA.barOpacity = v } }
                    SettingRow { label: "Widgets"; valueText: win.pct(win.pA.widgetOpacity); HSlider { value: win.pA.widgetOpacity; onMoved: v => win.pA.widgetOpacity = v } }
                    SettingRow { label: "Popups"; valueText: win.pct(win.pA.popupOpacity); HSlider { value: win.pA.popupOpacity; onMoved: v => win.pA.popupOpacity = v } }
                    SettingRow { label: "Lock screen"; valueText: win.pct(win.pA.lockOpacity); HSlider { value: win.pA.lockOpacity; onMoved: v => win.pA.lockOpacity = v } }
                    }
                    SettingsGroup { title: "BLUR & DIM"
                    SettingRow { label: "Blur"; description: "Shell = Haze blurs its own wallpaper (any compositor). Compositor = use the compositor's layer blur (see README)."
                        Segmented { options: [{label:"Off",value:"off"},{label:"Shell",value:"shell"},{label:"Compositor",value:"compositor"}]
                                    current: win.pA.blurMode; onPicked: v => win.pA.blurMode = v } }
                    SettingRow { label: "Blur strength"; valueText: win.pct(win.pA.blurStrength); HSlider { value: win.pA.blurStrength; onMoved: v => win.pA.blurStrength = v } }
                    SettingRow { label: "Dim it"; Segmented { options: [{label:"No",value:"off"},{label:"Whole picture",value:"whole"},{label:"Behind widgets",value:"behind"}]
                                 current: win.pA.dimMode; onPicked: v => win.pA.dimMode = v } }
                    SettingRow { label: "How dark"; valueText: win.pct(win.pA.dim); HSlider { value: win.pA.dim; onMoved: v => win.pA.dim = v } }
                    }
                    SettingsGroup { title: "SHAPE"
                    SettingRow { label: "Corner radius"; description: "Sharp ... fully rounded pill"; valueText: win.pct(win.pA.radius)
                        HSlider { value: win.pA.radius; onMoved: v => win.pA.radius = v } }
                    SettingRow { label: "Border width"; valueText: win.pA.borderPx + " px"
                        HSlider { from: 0; to: 4; stepSize: 1; value: win.pA.borderPx; onMoved: v => win.pA.borderPx = v } }
                    SettingRow { label: "Border opacity"; valueText: win.pct(win.pA.borderAlpha); HSlider { value: win.pA.borderAlpha; onMoved: v => win.pA.borderAlpha = v } }
                    SettingRow { label: "Border colour"; description: "Hex, e.g. #ffffff. Empty follows the palette."
                        HField { width: 140; text: win.pA.borderColor; placeholder: "auto"; onAccepted: t => win.pA.borderColor = /^#[0-9a-fA-F]{6}$/.test(t) ? t : "" } }
                    }
                    SettingsGroup { title: "COLOURS"
                    SettingRow { label: "Source"; Segmented { options: [{label:"Wallpaper",value:"wallpaper"},{label:"Manual accent",value:"manual"}]
                                 current: win.pA.colorSource; onPicked: v => win.pA.colorSource = v } }
                    SettingRow { label: "Engine"; description: HazePalette.status
                        Segmented { options: [{label:"matugen",value:"matugen"},{label:"Native",value:"native"}]
                                    current: win.pA.paletteEngine; onPicked: v => win.pA.paletteEngine = v } }
                    SettingRow { label: "Scheme"; Segmented { options: ["scheme-tonal-spot", "scheme-content", "scheme-expressive", "scheme-fruit-salad", "scheme-monochrome"]
                                 current: win.pA.matugenScheme; onPicked: v => win.pA.matugenScheme = v } }
                    SettingRow { label: "Dark mode"; Toggle { checked: win.pA.dark; onToggled: v => win.pA.dark = v } }
                    SettingRow { label: "Manual accent"; HField { width: 140; text: win.pA.accentSeed; onAccepted: t => { if (/^#[0-9a-fA-F]{6}$/.test(t)) win.pA.accentSeed = t } } }
                    }
                    SettingsGroup { title: "TYPE"
                    SettingRow { label: "Font"; HField { width: 200; text: win.pA.fontFamily; onAccepted: t => win.pA.fontFamily = t } }
                    SettingRow { label: "Mono font"; HField { width: 200; text: win.pA.monoFamily; onAccepted: t => win.pA.monoFamily = t } }
                    SettingRow { label: "Size"; valueText: win.pA.fontSize + " px"; HSlider { from: 10; to: 18; stepSize: 1; value: win.pA.fontSize; onMoved: v => win.pA.fontSize = v } }
                    }
                }

                // ===== Bar =====
                Page { id: p2; n: 2; current: win.page
                    SettingsGroup { title: "STYLE"
                    SettingRow { label: "Bar"; Segmented { options: [{label:"Island",value:"island"},{label:"Notch",value:"notch"},{label:"Attached",value:"attached"},{label:"Custom",value:"custom"},{label:"Off",value:"off"}]
                                 current: win.pB.mode; onPicked: v => win.pB.mode = v } }
                    SettingRow { visible: win.pB.mode === "custom"; label: "Position"
                        Segmented { options: [{label:"Top",value:"top"},{label:"Bottom",value:"bottom"}]
                                    current: win.pB.position; onPicked: v => win.pB.position = v } }
                    SettingRow { visible: win.pB.mode === "custom"; label: "Bar width"; valueText: win.pct(win.pB.widthPct)
                        HSlider { from: 0.3; to: 1; value: win.pB.widthPct; onMoved: v => win.pB.widthPct = v } }
                    SettingRow { label: "Height"; valueText: win.pB.height + " px"; HSlider { from: 26; to: 56; stepSize: 1; value: win.pB.height; onMoved: v => win.pB.height = v } }
                    SettingRow { label: "Edge margin"; valueText: win.pB.margin + " px"; HSlider { from: 0; to: 24; stepSize: 1; value: win.pB.margin; onMoved: v => win.pB.margin = v } }
                    SettingRow { label: "Gap between pills"; valueText: win.pB.spacing + " px"; HSlider { from: 2; to: 20; stepSize: 1; value: win.pB.spacing; onMoved: v => win.pB.spacing = v } }
                    SettingRow { label: "Tray icons"; description: "App icons such as NordVPN, Steam or Discord."; Toggle { checked: win.pB.tray; onToggled: v => win.pB.tray = v } }
                    SettingRow { label: "Auto-hide"; Toggle { checked: win.pB.autoHide; onToggled: v => win.pB.autoHide = v } }
                    }
                    SettingsGroup { title: "MODULES"
                    Repeater {
                        model: ["launcher", "workspaces", "media", "clock", "timers", "weather", "cava", "status"]
                        delegate: SettingRow {
                            required property string modelData
                            label: modelData.charAt(0).toUpperCase() + modelData.slice(1)
                            Segmented { options: ["left", "center", "right", "off"]; current: win.placeOf(parent.parent.parent.modelData)
                                        onPicked: v => win.place(parent.parent.parent.modelData, v) }
                        }
                    }
                    }
                }

                // ===== Widgets =====
                Page { id: p3; n: 3; current: win.page
                    SettingsGroup { title: "ADD A WIDGET"
                    SettingRow { label: "Click one to put it on your desktop"; description: "Add as many as you like, even several clocks. Then use Edit layout to place them; they can't overlap." }
                    Repeater {
                        model: ["Clocks", "Time tools", "Live"]
                        delegate: Column {
                            id: gcol
                            required property string modelData
                            Layout.fillWidth: true
                            spacing: 8
                            HText { text: gcol.modelData; dim: true; font.pixelSize: Theme.small; topPadding: 6 }
                            Flow {
                                width: parent.width; spacing: 10
                                Repeater {
                                    model: Gadgets.types.filter(t => t.group === gcol.modelData)
                                    delegate: Rectangle {
                                        id: gcard
                                        required property var modelData
                                        width: 176; height: 164; radius: 20
                                        color: gma.containsMouse ? Theme.hoverFill : Theme.alpha(Theme.surfaceTop, 0.5)
                                        Behavior on color { ColorAnimation { duration: Theme.fast } }
                                        GadgetPreview { type: gcard.modelData.id; opts: ({}); y: 6 }
                                        HText { x: 14; y: 124; text: gcard.modelData.title; font.weight: Font.DemiBold; font.pixelSize: Theme.small + 1 }
                                        HText { x: 14; y: 142; text: "Tap to add"; dim: true; font.pixelSize: Theme.small - 2 }
                                        MouseArea { id: gma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                                    onClicked: SettingsManager.addWidget(gcard.modelData.id) }
                                    }
                                }
                            }
                        }
                    }
                    }
                    SettingsGroup { title: "ON YOUR DESKTOP"
                    Repeater {
                        model: SettingsManager.manageIds
                        delegate: Rectangle {
                            id: orow
                            required property string modelData
                            readonly property var cfgv: SettingsManager.widgetCfg(modelData)
                            Layout.fillWidth: true
                            implicitHeight: Math.max(96, ocol.implicitHeight + 24); radius: 18
                            color: Theme.alpha(Theme.surfaceTop, 0.4)
                            GadgetPreview { id: opv; type: orow.cfgv.type || ""; opts: orow.cfgv; boxW: 128; boxH: 84; anchors.left: parent.left; anchors.leftMargin: 6; anchors.verticalCenter: parent.verticalCenter }
                            Column {
                                id: ocol
                                anchors.left: opv.right; anchors.leftMargin: 14; anchors.verticalCenter: parent.verticalCenter
                                spacing: 6
                                HText { text: Gadgets.title(orow.cfgv.type || ""); font.weight: Font.DemiBold }
                                Row {
                                    visible: orow.cfgv.type !== "tray" && SettingsManager.trayIds.length > 0
                                    spacing: 8
                                    HText { text: "Lives in"; dim: true; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: Theme.small }
                                    Segmented {
                                        options: [{ label: "Desktop", value: "" }].concat(SettingsManager.trayIds.map((k, i) => ({ label: "Tray " + (i + 1), value: k })))
                                        current: orow.cfgv.tray || ""
                                        onPicked: v => { if (v === "") SettingsManager.takeOut(orow.modelData); else SettingsManager.moveToTray(orow.modelData, v) }
                                    }
                                }
                                Repeater {
                                    model: Gadgets.opts(orow.cfgv.type || "")
                                    delegate: Row {
                                        id: orw
                                        required property var modelData
                                        spacing: 8
                                        HText { text: orw.modelData.label; dim: true; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: Theme.small }
                                        Segmented { options: orw.modelData.choices; current: orow.cfgv[orw.modelData.key] !== undefined ? orow.cfgv[orw.modelData.key] : orw.modelData.def
                                                    onPicked: v => { const p = {}; p[orw.modelData.key] = v; SettingsManager.setWidgetCfg(orow.modelData, p) } }
                                    }
                                }
                            }
                            HButton { text: "Remove"; minHeight: 30; anchors.right: parent.right; anchors.rightMargin: 14; anchors.verticalCenter: parent.verticalCenter
                                      onClicked: SettingsManager.removeWidget(orow.modelData) }
                        }
                    }
                    SettingRow { visible: SettingsManager.desktopIds.length === 0; label: "Nothing here yet"; description: "Pick something from the list above." }
                    SettingRow { label: "Arrange your widgets"; description: "Drag to move, scroll to resize, red \u00d7 to delete."
                        HButton { text: "Edit layout"; primary: true; onClicked: Ui.run("edit") } }
                    }
                }

                // ===== Wallpaper =====
                Page { id: p7; n: 7; current: win.page
                    SettingsGroup { title: "WALLPAPER"
                    SettingRow { label: "Random at login"; description: "Start each session on a different wallpaper."
                        Toggle { checked: win.pG.randomStart; onToggled: v => win.pG.randomStart = v } }
                    SettingRow { label: "Rotate wallpapers"; description: "Switch to another picture automatically."
                        Toggle { checked: win.pG.rotateEnabled; onToggled: v => win.pG.rotateEnabled = v } }
                    SettingRow { label: "Rotate every"; valueText: win.pG.rotateMinutes + " min"
                        HSlider { from: 1; to: 120; stepSize: 1; value: win.pG.rotateMinutes; onMoved: v => win.pG.rotateMinutes = v } }
                    SettingRow { label: "Shuffle"; description: "Random order instead of one after another."
                        Toggle { checked: win.pG.rotateShuffle; onToggled: v => win.pG.rotateShuffle = v } }
                    SettingRow { label: "Change now"; HButton { text: "Next wallpaper"; onClicked: Wallpapers.next() } }
                    SettingRow { label: "Wallpapers"; description: addStatus !== "" ? addStatus : "Click a picture to use it. Add your own and it joins the collection."
                        HButton { text: "Add wallpaper"; primary: true; onClicked: adder.running = true } }
                    Flow {
                        Layout.fillWidth: true; spacing: 10
                        Repeater {
                            model: win.wallpapers
                            delegate: Rectangle {
                                required property string modelData
                                width: 150; height: 88; radius: 14; clip: true; color: Theme.surfaceTop
                                border.width: win.pG.wallpaper === modelData ? 2 : 0; border.color: Theme.accent
                                Image { anchors.fill: parent; source: "file://" + parent.modelData; sourceSize.width: 320
                                        fillMode: Image.PreserveAspectCrop; asynchronous: true }
                                scale: wma.containsMouse ? 1.05 : 1
                                Behavior on scale { NumberAnimation { duration: Theme.fast; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.flowIn } }
                                MouseArea { id: wma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                            onClicked: win.pG.wallpaper = parent.modelData }
                            }
                        }
                    }
                    }
                    SettingsGroup { title: "WALLPAPER VISIBILITY"
                    SettingRow { label: "Show the wallpaper"; Toggle { checked: win.pD.showWallpaper; onToggled: v => win.pD.showWallpaper = v } }
                    }
                }

                // ===== Notifications =====
                Page { id: p8; n: 8; current: win.page
                    SettingsGroup { title: "Notifications"
                    SettingRow { label: "Pop-ups"; description: "Haze shows notifications itself. Stop any other notification daemon (mako, dunst, swaync) first."
                        Toggle { checked: SettingsManager.notify.popups; onToggled: v => SettingsManager.notify.popups = v } }
                    SettingRow { label: "Quiet mode"; description: "Keep notifications in the stack without pop-ups. Right-click the bell too."
                        Toggle { checked: SettingsManager.notify.dnd; onToggled: v => SettingsManager.notify.dnd = v } }
                    SettingRow { label: "Pop-up time"; valueText: SettingsManager.notify.seconds + " s"
                        HSlider { from: 3; to: 15; stepSize: 1; value: SettingsManager.notify.seconds; onMoved: v => SettingsManager.notify.seconds = v } }
                    }
                }

                // ===== Lock screen =====
                Page { id: p9; n: 9; current: win.page
                    SettingsGroup { title: "BACKGROUND"
                    SettingRow { label: "Picture"; Segmented { options: [{label:"Same as desktop",value:"desktop"},{label:"Random each time",value:"random"},{label:"Choose one",value:"pick"}]
                                 current: win.pL.bgMode; onPicked: v => win.pL.bgMode = v } }
                    Flow {
                        visible: win.pL.bgMode === "pick"
                        Layout.fillWidth: true; spacing: 10
                        Repeater {
                            model: win.wallpapers
                            delegate: Rectangle {
                                required property string modelData
                                width: 120; height: 70; radius: 14; clip: true; color: Theme.surfaceTop
                                border.width: win.pL.bgPath === modelData ? 2 : 0; border.color: Theme.accent
                                Image { anchors.fill: parent; source: "file://" + parent.modelData; sourceSize.width: 240; fillMode: Image.PreserveAspectCrop; asynchronous: true }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: win.pL.bgPath = parent.modelData }
                            }
                        }
                    }
                    SettingRow { label: "Blur"; Toggle { checked: win.pL.blur; onToggled: v => win.pL.blur = v } }
                    SettingRow { label: "Blur strength"; valueText: win.pct(win.pL.blurStrength)
                        HSlider { value: win.pL.blurStrength; onMoved: v => win.pL.blurStrength = v } }
                    SettingRow { label: "Slow drift"; description: "The picture gently zooms and pans."
                        Toggle { checked: win.pL.kenBurns; onToggled: v => win.pL.kenBurns = v } }
                    }
                    SettingsGroup { title: "CLOCK & TEXT"
                    SettingRow { label: "Clock style"; Segmented { options: [{label:"Big",value:"big"},{label:"Analog",value:"analog"},{label:"Flip",value:"flip"},{label:"Minimal",value:"minimal"}]
                                 current: win.pL.clockStyle; onPicked: v => win.pL.clockStyle = v } }
                    SettingRow { label: "Greeting"; Toggle { checked: win.pL.showGreeting; onToggled: v => win.pL.showGreeting = v } }
                    SettingRow { label: "Avatar"; description: "Uses ~/.face"; Toggle { checked: win.pL.showAvatar; onToggled: v => win.pL.showAvatar = v } }
                    }
                    SettingsGroup { title: "WIDGETS ON THE LOCK SCREEN"
                    SettingRow { label: "Show widgets"; Toggle { checked: win.pL.showWidgets; onToggled: v => win.pL.showWidgets = v } }
                    Repeater {
                        model: SettingsManager.widgetIds
                        delegate: SettingRow {
                            id: lrow
                            required property string modelData
                            label: Gadgets.title(SettingsManager.widgetCfg(modelData).type || "")
                            description: SettingsManager.widgetCfg(modelData).lockOnly === true ? "Lock screen only." : "Also on your desktop."
                            Toggle { visible: SettingsManager.widgetCfg(lrow.modelData).lockOnly !== true
                                     checked: SettingsManager.widgetCfg(lrow.modelData).lock === true
                                     onToggled: v => SettingsManager.setWidgetCfg(lrow.modelData, { lock: v }) }
                            HButton { visible: SettingsManager.widgetCfg(lrow.modelData).lockOnly === true; text: "Remove"; minHeight: 28
                                      onClicked: SettingsManager.removeWidget(lrow.modelData) }
                        }
                    }
                    HText { Layout.leftMargin: 14; Layout.topMargin: 6; dim: true; font.pixelSize: Theme.small; text: "Add a widget to the lock screen only:" }
                    Flow {
                        Layout.fillWidth: true
                        Layout.leftMargin: 14; Layout.rightMargin: 14; Layout.topMargin: 4; Layout.bottomMargin: 8
                        spacing: 6
                        Repeater {
                            model: Gadgets.types
                            delegate: HButton {
                                required property var modelData
                                text: "+ " + modelData.title; minHeight: 28
                                onClicked: SettingsManager.addLockWidget(modelData.id)
                            }
                        }
                    }
                    Item {
                        id: lockEd
                        Layout.fillWidth: true
                        Layout.leftMargin: 14; Layout.rightMargin: 14; Layout.topMargin: 6; Layout.bottomMargin: 12
                        visible: win.pL.showWidgets
                        implicitHeight: lay.height + 40
                        height: implicitHeight
                        Rectangle {
                            id: lay
                            width: Math.min(parent.width, 520); height: width * 9 / 16
                            radius: 14; color: Theme.surfaceTop; border.width: 1; border.color: Theme.border; clip: true
                            Rectangle {
                                width: parent.width * 0.38; height: parent.height * 0.52
                                x: (parent.width - width) / 2; y: parent.height * 0.16
                                radius: 10; color: Theme.alpha(Theme.text, 0.06)
                                HText { anchors.centerIn: parent; text: "Clock & password"; dim: true; font.pixelSize: Theme.small - 1 }
                            }
                            Repeater {
                                model: SettingsManager.widgetIds.filter(k => SettingsManager.widgetCfg(k).lock === true)
                                delegate: Rectangle {
                                    id: chip
                                    required property string modelData
                                    readonly property var c: SettingsManager.widgetCfg(modelData)
                                    width: 88; height: 34; radius: 10
                                    color: Theme.accentSoft; border.width: 1; border.color: Theme.accent
                                    x: (c.lx != null ? c.lx : c.x) * lay.width - width / 2
                                    y: (c.ly != null ? c.ly : c.y) * lay.height - height / 2
                                    HText { anchors.centerIn: parent; text: Gadgets.title(chip.c.type || ""); color: Theme.accentSoftText; font.pixelSize: Theme.small - 1 }
                                    MouseArea {
                                        anchors.fill: parent; cursorShape: Qt.SizeAllCursor
                                        onPositionChanged: m => {
                                            if (!pressed) return
                                            const p = mapToItem(lay, m.x, m.y)
                                            SettingsManager.setWidgetCfg(chip.modelData, { lx: Math.max(0.05, Math.min(0.95, p.x / lay.width)), ly: Math.max(0.06, Math.min(0.94, p.y / lay.height)) })
                                        }
                                    }
                                }
                            }
                        }
                        Row {
                            y: lay.height + 8; spacing: 10
                            HText { anchors.verticalCenter: parent.verticalCenter; dim: true; font.pixelSize: Theme.small; text: "Drag widgets to place them on the lock screen." }
                            HButton { text: "Same as desktop"; minHeight: 26
                                      onClicked: { for (const k of SettingsManager.widgetIds) SettingsManager.setWidgetCfg(k, { lx: undefined, ly: undefined }) } }
                        }
                    }
                    SettingRow { visible: SettingsManager.widgetIds.length === 0; label: "No widgets yet"; description: "Use the + buttons above." }
                    }
                    SettingsGroup { title: "TRY IT"
                    SettingRow { label: "Safe preview"; description: "Locks for 15 seconds, then unlocks by itself."
                        HButton { text: "Preview"; primary: true; onClicked: Ui.previewLock() } }
                    SettingRow { label: "Lock now"; description: "Needs your password to get back in."
                        HButton { text: "Lock"; onClicked: Ui.run("lock") } }
                    }
                }

                // ===== Motion =====
                Page { id: p4; n: 4; current: win.page
                    SettingsGroup { title: "ANIMATION"
                    SettingRow { label: "Animations"; Toggle { checked: win.pM.enabled; onToggled: v => win.pM.enabled = v } }
                    SettingRow { label: "Duration"; valueText: win.pM.duration + " ms"; HSlider { from: 60; to: 700; stepSize: 10; value: win.pM.duration; onMoved: v => win.pM.duration = v } }
                    SettingRow { label: "Easing"; Segmented { options: ["Liquid", "Flow", "OutCubic", "InOutCubic", "OutQuart", "OutExpo", "Linear"]; current: win.pM.easing; onPicked: v => win.pM.easing = v } }
                    SettingRow { label: "Pause for games"; description: "Hides the desktop layer and stops Cava while a fullscreen app is focused."
                        Toggle { checked: SettingsManager.desktop.pauseInFullscreen; onToggled: v => SettingsManager.desktop.pauseInFullscreen = v } }
                    SettingRow { label: "Game mode"; description: "Force the same pause on, whatever is running."
                        Toggle { checked: SettingsManager.desktop.gamingMode; onToggled: v => SettingsManager.desktop.gamingMode = v } }
                    SettingRow { label: "Hover scale"; valueText: win.pM.hoverScale.toFixed(2) + "×"; HSlider { from: 1; to: 1.2; value: win.pM.hoverScale; onMoved: v => win.pM.hoverScale = v } }
                    }
                }

                // ===== Cava =====
                Page { id: p5; n: 5; current: win.page
                    SettingsGroup { title: "VISUALIZER"
                    SettingRow { label: "Enabled"; Toggle { checked: win.pC.enabled; onToggled: v => win.pC.enabled = v } }
                    SettingRow { label: "Show in the bar"; description: "The Visualizer widget on the desktop is separate: add it in Widgets."; Segmented { options: [{label:"Yes",value:"bar"},{label:"No",value:"desktop"}] 
                                 current: win.pC.location; onPicked: v => win.pC.location = v } }
                    SettingRow { label: "Style"; Segmented { options: ["bars", "mirror", "dots"]; current: win.pC.style; onPicked: v => win.pC.style = v } }
                    SettingRow { label: "Bars"; valueText: "" + win.pC.bars; HSlider { from: 6; to: 64; stepSize: 1; value: win.pC.bars; onMoved: v => win.pC.bars = v } }
                    SettingRow { label: "Sensitivity"; valueText: "" + win.pC.sensitivity; HSlider { from: 20; to: 300; stepSize: 5; value: win.pC.sensitivity; onMoved: v => win.pC.sensitivity = v } }
                    SettingRow { label: "Smoothing"; valueText: "" + win.pC.smoothing; HSlider { from: 0; to: 100; stepSize: 1; value: win.pC.smoothing; onMoved: v => win.pC.smoothing = v } }
                    SettingRow { label: "Bar gap"; valueText: win.pct(win.pC.barSpacing); HSlider { from: 0; to: 1; value: win.pC.barSpacing; onMoved: v => win.pC.barSpacing = v } }
                    SettingRow { label: "Gradient from / to"; description: "Hex; empty follows the palette."
                        HField { width: 100; text: win.pC.gradientFrom; placeholder: "auto"; onAccepted: t => win.pC.gradientFrom = /^#[0-9a-fA-F]{6}$/.test(t) ? t : "" }
                        HField { width: 100; text: win.pC.gradientTo; placeholder: "auto"; onAccepted: t => win.pC.gradientTo = /^#[0-9a-fA-F]{6}$/.test(t) ? t : "" } }
                    Item { Layout.fillWidth: true; implicitHeight: 90
                        CavaVisualizer { id: cvPrev; anchors.fill: parent; anchors.margins: 10; active: win.page === 5 && win.open } }
                    SettingRow { label: "Status"; description: "Cava picks PipeWire or PulseAudio automatically. Play some audio."
                        HText { text: cvPrev.status === "no cava" ? "cava isn't installed (sudo dnf install cava)" : cvPrev.status; dim: true } }
                    }
                }

                // ===== Corners =====
                Page { id: p6; n: 6; current: win.page
                    SettingsGroup { title: "HOT CORNERS"
                    SettingRow { label: "Hover delay"; description: "How long to rest in the corner before it fires, so nothing opens by accident."
                        valueText: (win.pX.delayMs / 1000).toFixed(1) + " s"
                        HSlider { from: 300; to: 3000; stepSize: 100; value: win.pX.delayMs; onMoved: v => win.pX.delayMs = v } }
                    SettingRow { label: "Enabled"; Toggle { checked: win.pX.enabled; onToggled: v => win.pX.enabled = v } }
                    Repeater {
                        model: [{k:"topLeft",t:"Top-left"},{k:"topRight",t:"Top-right"},{k:"bottomLeft",t:"Bottom-left"},{k:"bottomRight",t:"Bottom-right"}]
                        delegate: SettingRow {
                            id: crow
                            required property var modelData
                            label: modelData.t
                            Segmented { options: ["none", "launcher", "calendar", "weather", "settings", "lock"]
                                        current: win.pX[crow.modelData.k]
                                        onPicked: v => win.pX[crow.modelData.k] = v }
                        }
                    }
                    }
                }

            }
        }
    }
}
