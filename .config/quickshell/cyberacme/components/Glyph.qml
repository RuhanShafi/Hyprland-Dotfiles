import QtQuick
import qs.theme

// A graphic by name, scaled to fit. Swap the artwork in theme/graphics/.
Item {
    id: root
    required property string name
    property color color: Theme.bone
    readonly property var entry: Graphics.find(name)
    readonly property bool missing: entry === null || image.status === Image.Error

    implicitWidth: 24; implicitHeight: 24

    Image {
        id: image
        anchors.fill: parent
        source: root.entry?.url ?? ""
        fillMode: Image.PreserveAspectFit
        sourceSize: Qt.size(root.width * 2, root.height * 2)
        mipmap: true; asynchronous: false
        visible: root.entry?.keepColours ?? false
    }
    // Uses only the shape of the artwork.
    ShaderEffect {
        anchors.fill: parent
        visible: !(root.entry?.keepColours ?? false) && !root.missing
        property color color: root.color
        property var source: ShaderEffectSource { sourceItem: image }
        fragmentShader: Qt.resolvedUrl("../theme/shaders/tint.frag.qsb")
    }
    // A missing graphic is obvious, but takes the same space.
    Rectangle { anchors.fill: parent; visible: root.missing; color: "transparent"; border { color: Theme.signal; width: 2 } }
}
