pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import qs.config

Singleton {
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property bool ready: (sink?.ready ?? false) && sink.audio !== null
    readonly property bool muted: ready && sink.audio.muted
    readonly property int percent: ready ? Math.round(sink.audio.volume * 100) : 0

    function step(by) {
        if (!ready) return;
        sink.audio.muted = false;
        // Never lowers a volume that something else set above 100.
        const next = percent + by * Config.volume.step;
        sink.audio.volume = Math.max(0, Math.min(by > 0 ? Math.max(100, percent) : next, next)) / 100;
    }
    // 0 to 1. Every volume bar goes through here.
    function set(level) { if (!ready) return; sink.audio.muted = false; sink.audio.volume = level; }
    function toggleMute() { if (ready) sink.audio.muted = !muted; }
    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }
}
