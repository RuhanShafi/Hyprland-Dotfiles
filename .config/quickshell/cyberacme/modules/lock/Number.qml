import QtQuick
import QtQuick.Effects
import qs.theme
import qs.components
import qs.services

// Two big digits. A new number builds up as the old one breaks apart.
Item {
    id: root
    property string value
    property var look: null            // { dark, shade }: which kind stands out on the picture
    property bool ending: false        // lines up on the right
    property real k: 1                 // drawn at this size rather than stretched, so that it stays sharp
    property color light: Theme.bone
    readonly property real size: 400 * k
    width: 560 * k; height: 344 * k
    property bool second: false
    onValueChanged: { if ((second ? two : one).text === value) return; (second ? one : two).text = value; second = !second; }
    Component.onCompleted: { one.text = value; }

    component Digits: Build {
        property alias text: digits.text
        anchors.fill: parent
        from: Qt.vector2d(0, shown ? 1 : -1); cell: 8; enter: 900; leave: 700
        TextMetrics { id: shape; font: digits.font; text: digits.text }
        Text {
            id: digits
            renderType: Text.CurveRendering // sharp corners at this size
            // By the shape of the digits, not the space around them.
            x: root.ending ? root.width - 20 * root.k - shape.tightBoundingRect.x - shape.tightBoundingRect.width : 20 * root.k - shape.tightBoundingRect.x
            y: 312 * root.k - baselineOffset
            font { family: Theme.display; bold: true; pixelSize: root.size; letterSpacing: -8 * root.k }
            color: root.look?.dark ? Theme.ink : root.light
            Behavior on color { ColorAnimation { duration: 600 } }
        }
    }
    Item {
        anchors.fill: parent
        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true; shadowColor: root.look?.dark ? Theme.bone : Theme.ink
            shadowBlur: 1; blurMax: 40; shadowVerticalOffset: root.look?.dark ? 0 : 8
            shadowOpacity: root.look?.dark ? 0.35 : root.look?.shade ?? 0.6
        }
        Digits { id: one; shown: !root.second }
        Digits { id: two; shown: root.second }
    }
}
