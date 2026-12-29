pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Mpris

Singleton {
    id: media

    property int selectedPlayerIndex: -1
    property real position: 0
    property real length: 0

    readonly property var players: Mpris.players.values

    readonly property MprisPlayer activePlayer: {
        const list = Mpris.players.values;
        if (!list || list.length === 0)
            return null;
        if (selectedPlayerIndex >= 0 && selectedPlayerIndex < list.length && list[selectedPlayerIndex])
            return list[selectedPlayerIndex];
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
    readonly property string artUrl: hasPlayer ? (activePlayer.trackArtUrl || "") : ""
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
            length = 0;
            return;
        }
        length = Math.max(0, activePlayer.length || 0);
        position = Math.max(0, Math.min(length > 0 ? length : 999999, activePlayer.position || 0));
    }

    onActivePlayerChanged: syncPosition()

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

    function selectPlayer(index: int): void {
        selectedPlayerIndex = index;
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
            activePlayer.position = Math.max(0, Math.min(length, seconds));
            position = seconds;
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
