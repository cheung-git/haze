pragma Singleton
import QtQuick
import Quickshell

// Catalogue of desktop gadgets (what Settings > Desktop > Widget gallery offers).
Singleton {
    id: root
    readonly property var types: [
        { id: "greeting",      title: "Greeting",       icon: "\uf185", file: "GreetingCard.qml", group: "Live",    desc: "Time-of-day hello with today's agenda." },
        { id: "system",        title: "System",         icon: "\uf2db", file: "SystemGadget.qml", group: "Live",    desc: "CPU, memory, GPU, temperature, battery.",
          opts: [{ key: "style", label: "Style", def: "lines", choices: [{ label: "Lines", value: "lines" }, { label: "Rings", value: "rings" }] }] },
        { id: "visualizer",    title: "Visualizer",     icon: "\uf001", file: "VisualizerCard.qml", group: "Live",  desc: "Audio bars driven by Cava.",
          opts: [{ key: "pill", label: "Pill background", def: false, choices: [{ label: "Off", value: false }, { label: "On", value: true }] },
                 { key: "full", label: "Width", def: true, choices: [{ label: "Full screen", value: true }, { label: "Compact", value: false }] }] },
        { id: "clock-digital", title: "Digital clock",  icon: "", file: "ClockDigital.qml", group: "Clocks",  desc: "Time and date." },
        { id: "clock-analog",  title: "Analog clock",   icon: "", file: "ClockAnalog.qml",  group: "Clocks",  desc: "Classic face with a sweeping second hand." },
        { id: "clock-minimal", title: "Minimal clock",  icon: "", file: "ClockMinimal.qml", group: "Clocks",  desc: "Huge thin numerals, stacked." },
        { id: "clock-flip",    title: "Flip clock",     icon: "", file: "ClockFlip.qml",    group: "Clocks",  desc: "Split-flap style digits." },
        { id: "date",          title: "Date",           icon: "", file: "DateCard.qml",     group: "Clocks",  desc: "Big day number and month." },
        { id: "calendar",      title: "Month calendar", icon: "", file: "MiniCalendar.qml", group: "Clocks",  desc: "This month at a glance." },
        { id: "timer",         title: "Timer",          icon: "", file: "TimerGadget.qml",  group: "Time tools", desc: "Countdown with presets and a ring alert." },
        { id: "stopwatch",     title: "Stopwatch",      icon: "", file: "Stopwatch.qml",    group: "Time tools", desc: "Start, stop, reset." },
        { id: "alarm",         title: "Alarm",          icon: "", file: "AlarmGadget.qml",  group: "Time tools", desc: "Daily alarm with a notification and sound." },
        { id: "tray",          title: "Widget tray",   icon: "\uf07b", file: "TrayGadget.qml",     group: "Live", desc: "A folder for widgets you use less." },
        { id: "keepawake",     title: "Keep awake",     icon: "\uf0f4", file: "KeepAwakeCard.qml", group: "Live", desc: "No idle lock or sleep while on." },
        { id: "record",        title: "Screen record",  icon: "\uf03d", file: "RecordCard.qml",    group: "Live", desc: "One-tap wf-recorder to Videos." },
        { id: "sleep",         title: "Auto-sleep",     icon: "\uf186", file: "SleepTimerCard.qml", group: "Time tools", desc: "Lock + suspend after X minutes idle." },
        { id: "pomodoro",      title: "Pomodoro",       icon: "", file: "Pomodoro.qml",     group: "Time tools", desc: "Focus / break cycles." },
        { id: "weather",       title: "Weather",        icon: "", file: "WeatherCard.qml",  group: "Live",    desc: "Current conditions for your city." },
        { id: "nowplaying",    title: "Now playing",    icon: "", file: "NowPlaying.qml",   group: "Live",    desc: "Track, artwork and media controls." },
        { id: "volume",        title: "Volume",         icon: "", file: "VolumeCard.qml",   group: "Live",    desc: "Slider and mute." },
        { id: "battery",       title: "Battery",        icon: "", file: "BatteryCard.qml",  group: "Live",    desc: "Charge level and state." },
        { id: "todo",          title: "To-do",          icon: "", file: "TodoCard.qml",     group: "Live",    desc: "Your open tasks; tick to complete." }
    ]
    function find(id) { for (const t of types) if (t.id === id) return t; return null }
    function file(id) { const t = find(id); return t ? t.file : "ClockDigital.qml" }
    function opts(id) { const t = find(id); return t && t.opts ? t.opts : [] }
    function title(id) { const t = find(id); return t ? t.title : id }

    // notification + sound for timers and alarms
    function ring(title, body) {
        Quickshell.execDetached(["notify-send", "-a", "Haze", "-u", "critical", title, body])
        Quickshell.execDetached(["sh", "-c",
            "paplay /usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga 2>/dev/null || paplay /usr/share/sounds/freedesktop/stereo/complete.oga 2>/dev/null || canberra-gtk-play -i alarm-clock-elapsed 2>/dev/null"])
    }
}
