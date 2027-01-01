import QtQuick
import qs.theme
import qs.components
import qs.services
import qs.config
import qs.modules.bar

// An opening onto the wallpaper, in whatever space is left. On the horizontal bar it also shows the music.
BarItem {
    id: root
    stretch: true; interactive: false
    readonly property bool across: bar.horizontal ?? false
    see: Math.max(width, height) >= 48

    Gap {
        anchors.fill: parent; visible: root.see
        origin: root.across ? Qt.vector2d(Sides.left(root.bar.screen?.name) + root.place, root.far ? root.bar.screen.height - height : 0) : Qt.vector2d(root.far ? root.bar.screen.width - width : 0, root.place)
        flip: root.far
        area: Qt.vector2d(root.bar.screen.width, root.bar.screen.height)
    }
    Loader {
        active: root.across && Config.bar.spectrum
        anchors.fill: parent
        sourceComponent: Item {
            id: levels
            readonly property int pitch: Math.floor(width / 6 / Spectrum.bars) * 6
            readonly property int start: Math.floor((width / 6 - Spectrum.bars * pitch / 6) / 2) * 6
            Component.onCompleted: Spectrum.watchers++
            Component.onDestruction: Spectrum.watchers--
            // Dark behind each level, so it shows on any wallpaper.
            Repeater {
                model: levels.pitch >= 12 ? Spectrum.bars : 0
                Rectangle {
                    required property int index
                    readonly property int level: Spectrum.levels[index] ?? 0
                    visible: level > 0
                    x: levels.start + index * levels.pitch - 6; width: levels.pitch + 6
                    height: Math.min(30, level * 6 + 6); y: 30 - height
                    color: Theme.ink
                }
            }
            Repeater {
                model: levels.pitch >= 12 ? Spectrum.bars : 0
                Rectangle {
                    required property int index
                    x: levels.start + index * levels.pitch; width: levels.pitch - 6
                    height: (Spectrum.levels[index] ?? 0) * 6; y: 30 - height
                    color: Theme.music
                }
            }
        }
    }
}
