import QtQuick
import qs.theme
import qs.config
import qs.components
import qs.services as S

// One thing in the column. Earlier ones are above the categories, and the chosen one is just below them.
Rectangle {
    id: root
    required property string modelData // its key
    property var near: []              // the part of the list that is in view
    property int first: 0              // where that part starts
    property var about: null           // kept while it goes
    readonly property int spot: near.findIndex(t => t.key === modelData)
    readonly property var latest: near[spot] ?? null
    onLatestChanged: if (latest) about = latest
    Component.onCompleted: { if (latest) about = latest; ready = true; }
    property bool ready: false
    property int off: 0
    readonly property int wanted: spot + first - S.Launcher.chosen
    onWantedChanged: if (spot >= 0) off = wanted
    readonly property bool on: off === 0
    readonly property bool urgent: about?.urgent ?? false
    readonly property color front: on ? Theme.ink : urgent ? Theme.signal : off === -1 ? Theme.mix(Theme.ink, Theme.bone, 0.7) : off < -1 ? Theme.mix(Theme.ink, Theme.bone, 0.38) : Theme.bone
    y: on ? 0 : off < 0 ? off * 58 - 130 : 98 + (off - 1) * 58
    height: on ? 92 : 52; width: 480
    visible: off >= -2
    color: on ? Theme.acid : Theme.mix(Theme.panel, Theme.ink, 0.25)
    Behavior on y { enabled: root.ready && Config.motion.enabled; NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
    Behavior on height { enabled: root.ready && Config.motion.enabled; NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

    Item {
        x: root.on ? 20 : 26; anchors.verticalCenter: parent.verticalCenter; width: root.on ? 42 : 26; height: width
        AppGlyph { visible: root.about?.symbol === ""; anchors.fill: parent; app: root.about?.symbol === "" ? root.about.look || "?" : ""; color: root.front; arrive: false }
        Glyph { visible: (root.about?.symbol ?? "") !== ""; anchors.fill: parent; name: root.about?.symbol || "app-window"; color: root.front }
    }
    Label {
        x: 80; width: parent.width - 98 - (tail.text ? tail.width + 14 : 0); anchors.verticalCenter: parent.verticalCenter
        role: "display"; font.pixelSize: root.on ? 34 : 20; fontSizeMode: Text.HorizontalFit; minimumPixelSize: root.on ? 21 : 18
        text: root.about?.name ?? ""; color: root.front
    }
    Label {
        id: tail
        anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter }
        width: Math.min(implicitWidth, 170); elide: Text.ElideMiddle; font.pixelSize: 14
        text: root.about && !root.on ? S.Launcher.note(root.about) : ""; color: root.off < 0 || root.urgent ? root.front : Theme.mix(Theme.quiet, Theme.bone, 0.4)
    }
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (root.on) S.Launcher.run(S.Launcher.act); else S.Launcher.choose(S.Launcher.chosen + root.off) }
}
