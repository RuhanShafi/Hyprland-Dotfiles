import QtQuick
import qs.theme
import qs.config
import qs.components
import qs.modules.settings
import qs.services as S

Item {
    id: root
    readonly property int most: Config.notifications.popups
    Item {
        width: 700; height: 936; clip: true
        Shot { width: 1664; height: 936; source: S.Settings.shot(6, true) }
        Rectangle { width: 64; height: 936; color: Theme.ink; Glyph { x: 18; y: 884; width: 28; height: 28; name: S.Notifications.silenced ? "bell-off" : "bell"; color: Theme.accent } }
        Repeater { model: root.most; Note { required property int index; x: 84; y: 790 - index * 134; opacity: (S.Notifications.silenced ? 0.25 : 1) * (1 - index * 0.16) } }
        Rectangle { x: 522; y: 914 - height; width: 3; height: root.most * 134 - 10; color: Theme.bone }
        Block { x: 546; y: 914 - root.most * 67 - 37; width: 126; height: 74; Title { x: 14; y: 12; font.pixelSize: 34; text: root.most } Small { x: 14; y: 50; font.pixelSize: 12; text: "at once" } }
        Block {
            x: 84; y: 40; width: 560; height: 122; outline: Theme.bone; outlineWidth: 2; topRight: 24
            Title { x: 24; y: 24; font.pixelSize: 68; text: S.Audio.percent }
            SegmentBar { x: 170; y: 46; width: 350; height: 34; count: 30; value: S.Audio.percent / 100 }
        }
        Block { x: 84; y: 166; width: 270; height: 34; Small { x: 12; y: 8; color: Theme.bone; font.bold: true; text: "Gone after " + Config.osd.levelMs / 1000 + " s" } }
    }
    Column {
        x: 748; y: -8; width: 712
        Option { path: "notifications.ms" }
        Option { path: "notifications.lowMs" }
        Option { path: "notifications.popups" }
        Line {
            id: silence
            path: "notifications.silence"; note: value > 0 ? "Until " + Qt.formatTime(new Date(value), "H:mm") + ". Urgent ones still pop up" : "Urgent ones still pop up"
            Row {
                anchors { right: parent.right; verticalCenter: parent.verticalCenter } spacing: 4
                Press { height: 36; size: 13; text: "Off"; selected: silence.value === 0; onPressed: S.Notifications.silence(0) }
                Press { height: 36; size: 13; text: "1 hour"; selected: silence.value > 0 && silence.value !== S.Notifications.morning(); onPressed: S.Notifications.silence(Date.now() + 3600000) }
                Press { height: 36; size: 13; text: "Until " + Config.notifications.morning; selected: silence.value > 0 && silence.value === S.Notifications.morning(); onPressed: S.Notifications.silence(S.Notifications.morning()) }
                Press { height: 36; size: 13; text: "Always"; selected: silence.value < 0; onPressed: S.Notifications.silence(-1) }
            }
        }
        Option { path: "nowPlaying.show" }
        Option { path: "nowPlaying.ms"; enabled: Config.nowPlaying.show; opacity: enabled ? 1 : 0.35 }
        Option { path: "osd.levelMs" }
        Option { path: "osd.eventMs" }
        Item {
            width: 712; height: 56
            Title { y: 26; font.pixelSize: 22; text: "Each app" }
            Row { anchors.right: parent.right; y: 32; Repeater { model: ["Pop up", "List", "Off"]; Small { required property string modelData; width: 92; horizontalAlignment: Text.AlignHCenter; text: modelData } } }
        }
        Small { visible: S.Notifications.apps.length === 0; topPadding: 18; text: "Apps appear here once they have sent something" }
        ListView {
            width: 712; height: 936 - 544 - 48; clip: true; boundsBehavior: Flickable.StopAtBounds
            model: S.Notifications.apps
            delegate: Item {
                id: who
                required property var modelData
                width: 712; height: 66
                Rectangle { y: 65; width: 712; height: 1; color: Theme.line }
                AppGlyph { y: 18; width: 30; height: 30; app: who.modelData.app; color: Theme.bone }
                Title { x: 52; anchors.verticalCenter: parent.verticalCenter; width: 340; elide: Text.ElideRight; text: who.modelData.name }
                Row {
                    anchors.right: parent.right; y: 12; spacing: 4
                    Repeater {
                        model: ["popup", "list", "off"]
                        Rectangle {
                            id: cell
                            required property string modelData
                            required property int index
                            readonly property bool on: S.Notifications.rule(who.modelData.app) === modelData
                            width: 88; height: 42; color: on ? [Theme.acid, Theme.bone, Theme.steel][index] : over.containsMouse ? Theme.dim : Theme.mix(Theme.tile, Theme.ink, 0.4)
                            Behavior on color { ColorAnimation { duration: Theme.quick } }
                            MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: S.Notifications.setRule(who.modelData.app, cell.modelData) }
                        }
                    }
                }
            }
        }
    }
}
