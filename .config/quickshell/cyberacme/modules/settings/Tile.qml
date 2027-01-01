import QtQuick
import QtQuick.Effects
import qs.theme
import qs.components
import qs.services as S

// A page on the moving overview. It has a bulge on the side it is heading for, and a notch for the next one behind.
Build {
    id: root
    required property int index
    property var belt                  // Front.qml, which knows where everything is
    readonly property var about: S.Settings.pages[index]
    readonly property bool on: S.Settings.tile === index
    readonly property real way: belt.way(index, belt.place)
    readonly property bool low: way >= belt.round / 2
    readonly property real body: low ? belt.lean : 0
    x: low ? belt.width - (way - belt.round / 2) : way - belt.each - belt.lean
    y: low ? belt.tall : 0
    width: belt.each + belt.lean; height: belt.tall
    visible: amount > 0 && x < belt.width && x + width > 0
    still: true; cell: 9; seed: index * 0.17 % 1; from: Qt.vector2d(0, low ? 1 : -1)
    // The others go first, the chosen one last.
    amount: Math.max(0, Math.min(1, on ? belt.amount * 1.75 - 0.05 : belt.amount * 1.25 - 0.17))
    Item {
        anchors.fill: parent
        layer.enabled: root.visible
        layer.effect: MultiEffect { maskEnabled: true; maskSource: root.low ? root.belt.lowMask : root.belt.highMask; maskThresholdMin: 0.5; maskSpreadAtMin: 0.2 }
        Rectangle { anchors.fill: parent; color: Theme.tile }
        Art { page: root.about.name; pad: root.belt.lean; width: parent.width; height: parent.height - 104 }
        Rectangle { anchors.fill: parent; color: Theme.ink; opacity: root.on ? 0 : 0.35 }
        Rectangle {
            y: parent.height - 104; width: parent.width; height: 104; color: root.on ? Theme.acid : Theme.bone
            Title { x: root.body + 20; y: 34 - height / 2; color: Theme.ink; text: root.about.name; font.pixelSize: Math.min(50, (root.belt.each - 50) / text.length / 0.72) }
            Label { x: root.body + 20; y: 70; width: root.belt.each - 90; font.pixelSize: 15; color: Theme.ink; text: root.belt.lines[root.about.name] ?? "" }
            Title { x: root.body + root.belt.each - width - 18; y: 98 - height; font.pixelSize: 24; color: Theme.ink; text: root.index + 1 }
        }
    }
    Plate { anchors.fill: parent; color: "transparent"; line: 6; points: root.low ? root.belt.lowShape : root.belt.highShape }
}
