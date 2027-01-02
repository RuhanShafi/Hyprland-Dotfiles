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
        // The corner of your screen where they appear, life size.
        readonly property string side: S.Sides.of(S.Settings.screen, "rail") === "right" ? "right" : "left"
        readonly property bool far: side === "right"
        readonly property int beside: 48
        id: corner
        MiniBars { anchors.fill: parent; zoom: 1; picture: 6; screen: S.Settings.output; topAt: "off"; railAt: corner.side }
        Column {
            id: cards
            x: corner.far ? 700 - 420 - corner.beside : corner.beside; y: 914 - height; spacing: 12; opacity: S.Notifications.silenced ? 0.25 : 1
            Repeater { model: root.most; Note { required property int modelData; index: root.most - 1 - modelData; far: corner.far } }
        }
        Item {
            id: span
            x: corner.far ? 60 : 490; y: cards.y; width: 150; height: cards.height
            Rectangle { x: corner.far ? 147 : 0; width: 3; height: parent.height; color: Theme.bone }
            Block { x: corner.far ? 0 : 24; y: (parent.height - 74) / 2; width: 126; height: 74; Title { x: 14; y: 12; font.pixelSize: 34; text: root.most } Small { x: 14; y: 50; font.pixelSize: 12; text: "at once" } }
        }
        // What the volume keys show.
        Item {
            x: corner.far ? 700 - width - corner.beside : corner.beside; y: 30; width: 594; height: 102
            Block { anchors.fill: parent; outline: Theme.accent; topRight: 30; flipX: corner.far }
            Rectangle { x: corner.far ? 546 : 0; width: 48; height: 102; color: Theme.accent; Glyph { x: 12; y: 39; name: "volume"; color: Theme.on(Theme.accent) } }
            Item { x: corner.far ? 0 : 48; Title { x: 20; y: 20; font.pixelSize: 68; text: S.Audio.percent } Ruler { x: 224; y: 12; value: S.Audio.percent / 100 } Small { x: 224; y: 76; color: Theme.quiet; text: S.Audio.sink?.description || "Speakers"; width: 298; elide: Text.ElideRight } }
        }
        Block { x: corner.far ? 700 - width - corner.beside : corner.beside; y: 138; width: 270; height: 34; Small { x: 12; y: 8; color: Theme.bone; font.bold: true; text: "Gone after " + Config.osd.levelMs / 1000 + " s" } }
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
