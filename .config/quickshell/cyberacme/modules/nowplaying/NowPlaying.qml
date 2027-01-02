import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.theme
import qs.config
import qs.components
import qs.services as S

// The top of the music popout as a small card, hanging from the track title in the bar.
// Clicks go through it. It sits above windows but below full-screen apps.
PanelWindow {
    id: root
    readonly property var item: S.Popouts.items.find(i => i.popout === "music" && i.bar.spot === undefined && i.bar.screen.name === S.NowPlaying.screen) ?? null
    WlrLayershell.namespace: "cyberacme:nowplaying"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    readonly property string on: screen?.name ?? ""
    readonly property bool beside: item?.bar.side === "rail" // the track title is on the vertical bar
    readonly property bool far: S.Sides.of(on, beside ? "rail" : "top") === (beside ? "right" : "bottom")
    anchors { top: !far || beside; bottom: far && !beside; left: !far || !beside; right: far && beside }
    margins {
        top: beside ? Math.max(S.Sides.top(on), Math.min((screen?.height ?? 1080) - S.Sides.bottom(on) - implicitHeight, item.place)) : S.Sides.top(on); bottom: S.Sides.bottom(on); right: S.Sides.right(on)
        left: S.Sides.left(on) + (beside ? 0 : 5 + Math.max(0, Math.min((screen?.width ?? 1920) - S.Sides.left(on) - S.Sides.right(on) - implicitWidth - 5, item?.place ?? 0)))
    }
    // As wide as the title above it.
    implicitWidth: Math.max(390, beside ? 0 : (item?.width ?? 0) - 8); implicitHeight: 117
    color: "transparent"
    mask: Region {}

    Build {
        anchors.fill: parent
        shown: S.NowPlaying.shown && root.backingWindowVisible
        from: root.beside ? Qt.vector2d(root.far ? 1 : -1, 0) : Qt.vector2d(0, root.far ? 1 : -1)
        Block { anchors.fill: parent; outline: Theme.music; bottomRight: 22; flipX: root.beside && root.far; flipY: !root.beside && root.far }
        // Joined to the bar, so no line on that side.
        Rectangle { visible: S.Sides.on(root.on, root.beside ? "rail" : "top"); x: !root.beside ? Theme.stroke : root.far ? parent.width - width : 0; y: root.beside ? Theme.stroke : root.far ? parent.height - height : 0; width: root.beside ? Theme.stroke : parent.width - 2 * Theme.stroke; height: root.beside ? parent.height - 2 * Theme.stroke : Theme.stroke; color: Theme.ink }
        Cover { x: 3; y: root.beside || root.far ? 3 : 0; width: root.beside ? 111 : 114; height: width; source: S.NowPlaying.cover }
        // Only the words rebuild for a new track.
        Build {
            id: words
            x: 132; y: root.beside || root.far ? 3 : 0; width: root.width - 150; height: 114
            Label { y: 11; width: parent.width; role: "display"; font.pixelSize: 20; minimumPixelSize: 14; fontSizeMode: Text.HorizontalFit; text: S.NowPlaying.title }
            Label { y: 40; width: parent.width; font.pixelSize: 15; text: S.NowPlaying.artist }
            Label { y: 62; width: parent.width; font.pixelSize: 13; text: S.NowPlaying.album; color: Theme.quiet }
            AppGlyph { y: 87; width: 16; height: 16; app: "spotify"; color: Theme.music }
            Label { x: 24; y: 87; font.pixelSize: 13; text: "Playing in Spotify" }
        }
        Connections { target: S.NowPlaying; function onTitleChanged() { words.again(); } }
    }
}
