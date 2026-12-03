pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.settings

// User data (calendar events + tasks) lives apart from settings so a settings reset never
// eats your agenda:  ~/.local/share/haze/data.json
//   event: { id, title, date: "YYYY-MM-DD", start: "07:00", end: "08:00", note }
//   task : { id, title, done }
Singleton {
    id: root

    readonly property string dir: Quickshell.env("HOME") + "/.local/share/haze"
    property bool ready: false

    readonly property alias events: data.events
    readonly property alias tasks: data.tasks

    function _id() { return Date.now().toString(36) + Math.random().toString(36).slice(2, 6) }

    function addTask(title) {
        if (!title.trim()) return
        data.tasks = data.tasks.concat([{ id: _id(), title: title.trim(), done: false }])
    }
    function toggleTask(id) {
        data.tasks = data.tasks.map(t => t.id === id ? Object.assign({}, t, { done: !t.done }) : t)
    }
    function removeTask(id) { data.tasks = data.tasks.filter(t => t.id !== id) }

    function addEvent(ev) { data.events = data.events.concat([Object.assign({ id: _id(), note: "" }, ev)]) }
    function removeEvent(id) { data.events = data.events.filter(e => e.id !== id) }

    function key(d) {
        const p = n => (n < 10 ? "0" : "") + n
        return d.getFullYear() + "-" + p(d.getMonth() + 1) + "-" + p(d.getDate())
    }
    function eventsOn(d) {
        const k = key(d)
        return data.events.filter(e => e.date === k).sort((a, b) => a.start.localeCompare(b.start))
    }
    function countOn(d) { return eventsOn(d).length }

    FileView {
        path: root.ready ? root.dir + "/data.json" : ""
        watchChanges: false
        printErrors: false
        onAdapterUpdated: writeAdapter()
        onLoadFailed: error => { if (error === FileViewError.FileNotFound) writeAdapter() }
        adapter: JsonAdapter {
            id: data
            property var events: []
            property var tasks: []
        }
    }

    Process {
        running: true
        command: ["mkdir", "-p", root.dir]
        onExited: root.ready = true
    }
}
