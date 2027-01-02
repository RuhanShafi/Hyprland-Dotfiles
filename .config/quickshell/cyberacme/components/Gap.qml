import QtQuick
import qs.theme
import qs.config

// An opening in a bar onto the real wallpaper, with squares of it lined up on top.
ShaderEffect {
    id: root
    property vector2d origin: Qt.vector2d(0, 0) // where it is on the screen
    property vector2d area: Qt.vector2d(1920, 1080)
    property real cell: 6
    property bool flip: false          // open to the left or the top instead
    readonly property real turned: flip ? 1 : 0
    property color light: Theme.bone
    property color dark: Theme.ink
    readonly property vector2d size: Qt.vector2d(width, height)
    readonly property real reach: Math.min(150, Math.max(width, height) * 0.42)
    readonly property real exact: Theme.wallpaperMoves ? 0 : 1

    // Two copies take turns. A new wallpaper loads in the hidden one, then replaces the other square by square.
    component Copy: Image {
        width: Math.round(root.area.x / root.cell); height: Math.round(root.area.y / root.cell)
        sourceSize: Qt.size(width, height)
        fillMode: Image.PreserveAspectCrop // the same fit as skwd
        asynchronous: true; cache: false; visible: false
        onStatusChanged: root.swap()
    }
    Copy { id: one }
    Copy { id: two }
    // Children, for the same reason as in Mosh.
    component Shot: ShaderEffectSource { width: one.width; height: one.height; visible: false; smooth: false }
    Shot { id: firstShot; sourceItem: one }
    Shot { id: secondShot; sourceItem: two }
    readonly property ShaderEffectSource first: firstShot
    readonly property ShaderEffectSource second: secondShot
    property bool useSecond: false
    property bool started: false
    property real blend: useSecond ? 1 : 0
    Behavior on blend { enabled: root.started && Config.motion.enabled; NumberAnimation { duration: 700 } }

    function load() {
        const next = useSecond ? one : two;
        if ((useSecond ? two : one).source !== Theme.wallpaper) next.source = Theme.wallpaper;
    }
    function swap() {
        const next = useSecond ? one : two;
        if (next.status !== Image.Ready || next.source !== Theme.wallpaper) return;
        useSecond = !useSecond; started = true;
    }
    Connections { target: Theme; function onWallpaperChanged() { root.load(); } }
    Component.onCompleted: load()
    fragmentShader: Qt.resolvedUrl("../theme/shaders/gap.frag.qsb")
}
