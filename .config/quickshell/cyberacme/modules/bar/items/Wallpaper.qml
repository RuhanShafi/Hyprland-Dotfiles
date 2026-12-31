import QtQuick
import qs.theme
import qs.components
import qs.services
import qs.config
import qs.modules.bar

// Fills whatever space is left. On the top bar it also shows the music.
BarItem {
    id: root
    stretch: true; interactive: false
    readonly property bool across: bar.horizontal ?? false
    DitherStrip {
        id: strip
        x: root.across ? 4 : 0
        width: root.across ? Math.floor((parent.width - 8) / cell) * cell : 48
        height: root.across ? 30 : Math.floor((parent.height - 8) / cell) * cell
        visible: Math.max(width, height) >= 48 && Math.min(width, height) > 0
        ends: 1; colour: 1
    }
    Loader {
        active: root.across && Config.bar.spectrum
        x: strip.x; width: strip.width; height: 30
        sourceComponent: Item {
            readonly property int pitch: Math.floor(width / 6 / Spectrum.bars) * 6
            Component.onCompleted: Spectrum.watchers++
            Component.onDestruction: Spectrum.watchers--
            Repeater {
                model: parent.pitch >= 12 ? Spectrum.bars : 0
                // Dark behind each level, so it shows on any wallpaper.
                Rectangle {
                    required property int index
                    readonly property int level: Spectrum.levels[index] ?? 0
                    readonly property int pitch: parent.pitch
                    visible: level > 0
                    x: Math.floor((strip.width / 6 - Spectrum.bars * pitch / 6) / 2) * 6 + index * pitch - 6
                    width: pitch + 6; height: Math.min(30, level * 6 + 6); y: 30 - height
                    color: Theme.ink; z: 0
                }
            }
            Repeater {
                model: parent.pitch >= 12 ? Spectrum.bars : 0
                Rectangle {
                    required property int index
                    readonly property int pitch: parent.pitch
                    x: Math.floor((strip.width / 6 - Spectrum.bars * pitch / 6) / 2) * 6 + index * pitch
                    width: pitch - 6; height: (Spectrum.levels[index] ?? 0) * 6; y: 30 - height
                    color: Theme.music; z: 1
                }
            }
        }
    }
}
