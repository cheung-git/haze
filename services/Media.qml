pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Mpris

// Picks the player you are actually listening to: a playing one wins (the one that started most
// recently if several play); otherwise the last one that played; stale players with nothing loaded
// are ignored. playerctld (a proxy that duplicates other players) is skipped.
Singleton {
    id: root

    property var lastPlaying: null
    readonly property var players: Mpris.players.values.filter(p => (p.dbusName || "").indexOf("playerctld") < 0)

    Instantiator {
        model: Mpris.players
        delegate: QtObject {
            required property var modelData
            readonly property var st: modelData.playbackState
            onStChanged: if (st === MprisPlaybackState.Playing) root.lastPlaying = modelData
            Component.onCompleted: if (st === MprisPlaybackState.Playing && !root.lastPlaying) root.lastPlaying = modelData
        }
    }

    readonly property var player: {
        const list = players
        const playing = list.filter(p => p.playbackState === MprisPlaybackState.Playing)
        if (playing.length > 0)
            return (root.lastPlaying && playing.indexOf(root.lastPlaying) >= 0) ? root.lastPlaying : playing[0]
        if (root.lastPlaying && list.indexOf(root.lastPlaying) >= 0 && root.lastPlaying.trackTitle) return root.lastPlaying
        for (const p of list) if (p.trackTitle) return p
        return null
    }
    readonly property bool available: player !== null
    readonly property bool playing: player ? player.playbackState === MprisPlaybackState.Playing : false
    readonly property string title:  player && player.trackTitle  ? player.trackTitle  : ""
    readonly property string artist: player && player.trackArtist ? player.trackArtist : ""
    readonly property string art:    player && player.trackArtUrl ? player.trackArtUrl : ""
    readonly property real   length: player ? player.length : 0
    readonly property real   position: player ? player.position : 0

    // Browsers report canPlay/canPause/canGoNext unreliably and Quickshell's helpers silently do nothing
    // when they say no, so talk to the player's D-Bus interface directly.
    function call(method) {
        if (!player || !player.dbusName) return
        Quickshell.execDetached(["busctl", "--user", "call", player.dbusName, "/org/mpris/MediaPlayer2",
                                 "org.mpris.MediaPlayer2.Player", method])
    }
    function toggle() { call("PlayPause") }
    function next()   { call("Next") }
    function prev()   { call("Previous") }

    // MPRIS doesn't push position updates; poll while playing.
    Timer {
        interval: 1000; repeat: true
        running: root.playing
        onTriggered: if (root.player) root.player.positionChanged()
    }
}
