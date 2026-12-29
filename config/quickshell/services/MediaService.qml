pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Mpris

Singleton {
    id: media

    // Track user-chosen player by stable D-Bus name rather than volatile array index
    property string selectedPlayerDbusName: ""
    property real position: 0

    readonly property var players: Mpris.players.values

    readonly property MprisPlayer activePlayer: {
        const list = Mpris.players.values;
        if (!list || list.length === 0)
            return null;
        if (selectedPlayerDbusName.length > 0) {
            for (let j = 0; j < list.length; j++) {
                if (list[j] && list[j].dbusName === selectedPlayerDbusName)
                    return list[j];
            }
        }
        for (let i = 0; i < list.length; i++) {
            if (list[i] && list[i].playbackState === MprisPlaybackState.Playing)
                return list[i];
        }
        return list[0];
    }

    readonly property bool hasPlayer: activePlayer !== null
    readonly property bool isPlaying: hasPlayer && activePlayer.playbackState === MprisPlaybackState.Playing
    readonly property string title: hasPlayer ? (activePlayer.trackTitle || activePlayer.identity || "Playing") : ""
    readonly property string artist: hasPlayer ? (activePlayer.trackArtist || "") : ""
    readonly property string album: hasPlayer ? (activePlayer.trackAlbum || "") : ""
    readonly property string identity: hasPlayer ? (activePlayer.identity || "Media") : ""
    readonly property string rawArtUrl: hasPlayer ? (activePlayer.trackArtUrl || "") : ""
    readonly property string artUrl: {
        const u = String(rawArtUrl || "").trim();
        if (u.startsWith("https://") || u.startsWith("http://") || u.startsWith("file://"))
            return u;
        return "";
    }
    readonly property real length: hasPlayer ? Math.max(0, activePlayer.length || 0) : 0
    readonly property bool canSeek: hasPlayer && !!activePlayer.canSeek
    readonly property bool canGoNext: hasPlayer && !!activePlayer.canGoNext
    readonly property bool canGoPrevious: hasPlayer && !!activePlayer.canGoPrevious
    readonly property bool canTogglePlaying: hasPlayer && !!activePlayer.canTogglePlaying
    readonly property bool shuffleSupported: hasPlayer && !!activePlayer.shuffleSupported
    readonly property bool shuffle: hasPlayer && !!activePlayer.shuffle
    readonly property bool loopSupported: hasPlayer && !!activePlayer.loopSupported
    readonly property int loopState: hasPlayer ? activePlayer.loopState : MprisLoopState.None

    readonly property string summary: {
        if (!hasPlayer)
            return "";
        if (artist.length > 0 && title.length > 0)
            return `${title} — ${artist}`;
        return title;
    }

    function syncPosition(): void {
        if (!activePlayer) {
            position = 0;
            return;
        }
        const len = length;
        position = Math.max(0, Math.min(len > 0 ? len : 999999, activePlayer.position || 0));
    }

    onActivePlayerChanged: syncPosition()

    Connections {
        target: media.activePlayer
        function onPostTrackChanged(): void {
            media.syncPosition();
        }
        function onLengthChanged(): void {
            media.syncPosition();
        }
        function onPlaybackStateChanged(): void {
            media.syncPosition();
        }
    }

    Timer {
        interval: 1000
        repeat: true
        running: media.hasPlayer && ShellState.dashboardOpen
        triggeredOnStart: true
        onTriggered: {
            if (media.activePlayer) {
                media.activePlayer.positionChanged();
                media.syncPosition();
            }
        }
    }

    function formatTime(secs: real): string {
        const total = Math.max(0, Math.floor(secs));
        const m = Math.floor(total / 60);
        const s = total % 60;
        return `${m}:${s < 10 ? "0" : ""}${s}`;
    }

    function selectPlayerByDbusName(dbusName: string): void {
        selectedPlayerDbusName = String(dbusName || "");
        syncPosition();
    }

    function selectPlayer(index: int): void {
        const list = Mpris.players.values;
        if (index >= 0 && index < list.length && list[index])
            selectedPlayerDbusName = String(list[index].dbusName || "");
        else
            selectedPlayerDbusName = "";
        syncPosition();
    }

    function togglePlay(): void {
        if (activePlayer && activePlayer.canTogglePlaying)
            activePlayer.togglePlaying();
    }

    function next(): void {
        if (activePlayer && activePlayer.canGoNext)
            activePlayer.next();
    }

    function previous(): void {
        if (activePlayer && activePlayer.canGoPrevious)
            activePlayer.previous();
    }

    function seekTo(seconds: real): void {
        if (activePlayer && activePlayer.canSeek) {
            const clamped = Math.max(0, Math.min(length, seconds));
            activePlayer.position = clamped;
            position = clamped;
        }
    }

    function toggleShuffle(): void {
        if (activePlayer && activePlayer.shuffleSupported)
            activePlayer.shuffle = !activePlayer.shuffle;
    }

    function cycleLoop(): void {
        if (!activePlayer || !activePlayer.loopSupported)
            return;
        if (activePlayer.loopState === MprisLoopState.None)
            activePlayer.loopState = MprisLoopState.Playlist;
        else if (activePlayer.loopState === MprisLoopState.Playlist)
            activePlayer.loopState = MprisLoopState.Track;
        else
            activePlayer.loopState = MprisLoopState.None;
    }
}
