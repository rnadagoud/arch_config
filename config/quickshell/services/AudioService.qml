pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

Singleton {
    id: audio

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property PwNode source: Pipewire.defaultAudioSource

    // Hardware audio devices (excluding app streams and monitor loopbacks)
    readonly property var sinks: {
        const list = Pipewire.nodes.values;
        const out = [];
        for (let i = 0; i < list.length; i++) {
            const n = list[i];
            if (n && n.audio && n.isSink && !n.isStream)
                out.push(n);
        }
        return out;
    }

    readonly property var sources: {
        const list = Pipewire.nodes.values;
        const out = [];
        for (let i = 0; i < list.length; i++) {
            const n = list[i];
            if (n && n.audio && !n.isSink && !n.isStream) {
                const nm = String(n.name || "").toLowerCase();
                if (!nm.endsWith(".monitor"))
                    out.push(n);
            }
        }
        return out;
    }

    // Bind default + all hardware nodes so descriptions, volumes, and mute states are live
    PwObjectTracker {
        objects: {
            const all = [];
            if (audio.sink) all.push(audio.sink);
            if (audio.source) all.push(audio.source);
            const sk = audio.sinks;
            for (let i = 0; i < sk.length; i++) all.push(sk[i]);
            const sr = audio.sources;
            for (let j = 0; j < sr.length; j++) all.push(sr[j]);
            return all;
        }
    }

    function friendlyName(node: var, fallback: string): string {
        if (!node)
            return fallback;
        const nick = node.nickname ? String(node.nickname).trim() : "";
        const desc = node.description ? String(node.description).trim() : "";
        const nm = node.name ? String(node.name).trim() : "";
        return nick || desc || nm || fallback;
    }

    readonly property bool ready: sink !== null && sink.ready && sink.audio !== null
    readonly property bool micReady: source !== null && source.ready && source.audio !== null

    readonly property real volume: ready ? sink.audio.volume : 0.0
    readonly property int volumePercent: Math.round(volume * 100)
    readonly property bool muted: ready ? sink.audio.muted : false

    readonly property real micVolume: micReady ? source.audio.volume : 0.0
    readonly property int micVolumePercent: Math.round(micVolume * 100)
    readonly property bool micMuted: micReady ? source.audio.muted : true

    readonly property string activeSinkName: friendlyName(sink, "No Output")
    readonly property string activeSourceName: friendlyName(source, "No Mic")

    readonly property string volumeGlyph: {
        if (!ready || muted || volumePercent <= 0)
            return "󰝟";
        if (volumePercent < 35)
            return "󰕿";
        if (volumePercent < 70)
            return "󰖀";
        return "󰕾";
    }

    function setVolume(val: real): void {
        if (!ready)
            return;
        sink.audio.volume = Math.max(0.0, Math.min(1.5, val));
    }

    function stepVolume(delta: real): void {
        if (!ready)
            return;
        if (muted && delta > 0)
            sink.audio.muted = false;
        setVolume(volume + delta);
    }

    function toggleMute(): void {
        if (!ready)
            return;
        sink.audio.muted = !sink.audio.muted;
    }

    function setMicVolume(val: real): void {
        if (!micReady)
            return;
        source.audio.volume = Math.max(0.0, Math.min(1.5, val));
    }

    function toggleMicMute(): void {
        if (!micReady)
            return;
        source.audio.muted = !source.audio.muted;
    }

    function setDefaultSink(node: var): void {
        if (node)
            Pipewire.preferredDefaultAudioSink = node;
    }

    function setDefaultSource(node: var): void {
        if (node)
            Pipewire.preferredDefaultAudioSource = node;
    }
}
