pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

Singleton {
    id: root
    readonly property var source: Pipewire.defaultAudioSource
    readonly property bool ready: (source?.ready ?? false) && source.audio !== null
    readonly property bool muted: ready && source.audio.muted
    readonly property int percent: ready ? Math.round(source.audio.volume * 100) : 0
    // Turn on only while something shows the live level.
    property bool listening: false
    readonly property real peak: listening && meter.peaks.length > 0 ? Math.max(...meter.peaks) : 0

    function toggleMute() { if (!ready) return false; source.audio.muted = !muted; return true; }
    PwObjectTracker { objects: [Pipewire.defaultAudioSource] }
    PwNodePeakMonitor { id: meter; node: root.source; enabled: root.listening && root.ready }
}
