import QtQuick
import qs.theme

// The wallpaper broken into squares. Only redrawn when the wallpaper or the size changes.
ShaderEffect {
    id: root
    property int cell: 6
    property vector2d fade: Qt.vector2d(0, 1)  // which way it thins out; (0,0) for not at all
    property real ends: 0                      // 1 to fade at both ends of the longer side
    property real colour: 0                    // 1 keeps the wallpaper's colours
    property color light: Theme.bone
    property color dark: Theme.ink
    readonly property vector2d cells: Qt.vector2d(Math.max(1, Math.round(width / cell)), Math.max(1, Math.round(height / cell)))
    // Shows the middle of the wallpaper in the strip's own shape, so nothing is squashed.
    readonly property vector2d crop: {
        const shape = (width / Math.max(1, height)) / (16 / 9);
        return shape < 1 ? Qt.vector2d(shape, 1) : Qt.vector2d(1, 1 / shape);
    }

    // Two copies take turns: a new wallpaper loads in the hidden one, then they crossfade.
    component Copy: Image {
        // Each square needs one pixel, so a tiny copy is enough.
        sourceSize: Qt.size(160, 90)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true; cache: false; visible: false
        onStatusChanged: root.swap()
    }
    readonly property Copy first: Copy {}
    readonly property Copy second: Copy {}
    property bool useSecond: false
    property bool started: false
    property real blend: useSecond ? 1 : 0
    Behavior on blend { enabled: root.started; NumberAnimation { duration: Theme.slow * 2; easing.type: Easing.InOutQuad } }

    function load() {
        const next = useSecond ? first : second;
        if ((useSecond ? second : first).source !== Theme.wallpaper) next.source = Theme.wallpaper;
    }
    function swap() {
        const next = useSecond ? first : second;
        if (next.status !== Image.Ready || next.source !== Theme.wallpaper) return;
        useSecond = !useSecond;
        started = true;
    }
    Connections { target: Theme; function onWallpaperChanged() { root.load(); } }
    Component.onCompleted: load()

    visible: started
    fragmentShader: Qt.resolvedUrl("../theme/shaders/dither.frag.qsb")
}
