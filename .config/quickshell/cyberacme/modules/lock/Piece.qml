import QtQuick
import QtQuick.Effects
import qs.theme
import qs.components

// One thing on a lock screen, where Places.qml has it. Its contents use `front` and the two behind it for their colours.
Item {
    id: root
    required property var places
    required property string part
    property color picked: Theme.accent // the picture's own colour
    property bool stretch: true        // not for what draws itself at its size
    readonly property var r: places.rects[part] ?? null
    readonly property bool plate: r?.plate ?? true
    readonly property real k: r?.k ?? 1
    readonly property bool turned: r?.right ?? false
    readonly property var look: places.look(part)
    readonly property bool dark: look.dark
    readonly property color front: dark ? Theme.ink : r?.colour === "picture" ? picked : Theme.bone
    readonly property color behind: dark ? Theme.bone : Theme.ink
    readonly property color soft: plate && !dark ? Theme.steel : Theme.mix(front, behind, plate ? 0.35 : 0.15)
    readonly property color faint: plate && !dark ? Theme.line : Theme.mix(front, behind, 0.65)
    x: r?.x ?? 0; y: r?.y ?? 0
    width: (r?.wide ?? 0) * (stretch ? 1 : k); height: (r?.tall ?? 0) * (stretch ? 1 : k)
    scale: stretch ? k : 1; transformOrigin: Item.TopLeft
    readonly property bool on: r?.on ?? false
    visible: on || !coming.gone
    // Small things on the bare picture get a shadow to stand out.
    readonly property bool loose: !plate && stretch
    default property alias content: inside.data
    Build {
    id: coming
    anchors.fill: parent; shown: root.on; from: Qt.vector2d(0, 1); enter: 500; leave: 300
    Item {
        id: inside
        anchors.fill: parent
        layer.enabled: root.loose && root.visible
        layer.textureSize: Qt.size(Math.ceil((width + 48) * root.k), Math.ceil((height + 48) * root.k))
        layer.sourceRect: Qt.rect(-24, -24, width + 48, height + 48)
        layer.effect: MultiEffect { shadowEnabled: true; shadowColor: root.behind; shadowBlur: 0.8; blurMax: 24; shadowOpacity: 1; autoPaddingEnabled: false }
    }
    }
}
