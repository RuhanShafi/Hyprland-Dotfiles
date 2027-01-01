import QtQuick
import qs.theme
import qs.config
import qs.components
import qs.modules.settings
import qs.services as S

Item {
    id: root
    property real moment: 0.55
    Row {
        spacing: 12
        Repeater {
            model: 5
            Item {
                id: frame
                required property int index
                readonly property bool on: Math.min(4, Math.floor(root.moment * 5)) === index
                width: 282; height: 400
                Rectangle { anchors.fill: parent; color: Theme.ink; border { width: frame.on ? 4 : 1; color: frame.on ? Theme.acid : Theme.line } }
                Build {
                    still: true; seed: 0.37; cell: 9; from: Qt.vector2d(0, 1); amount: frame.on ? Math.max(0.02, root.moment) : [0.12, 0.34, 0.55, 0.76, 1][frame.index]
                    x: 6; y: 6; width: 270; height: 388
                    Item {
                        anchors.fill: parent; clip: true
                        Image { x: -200; width: 690; height: 388; source: S.Settings.shot(5, true); asynchronous: true }
                        Block { y: 288; width: 270; height: 100; color: Theme.acid; topRight: 26; Title { x: 20; y: 28; font.pixelSize: 44; text: "Open"; color: Theme.ink } }
                    }
                }
                Title { y: 412; font.pixelSize: 20; text: Math.round((frame.on ? root.moment : frame.index / 4) * 300 * Config.motion.speed) + " ms"; color: frame.on ? Theme.acid : Theme.mix(Theme.quiet, Theme.bone, 0.45) }
            }
        }
    }
    MouseArea { width: 1460; height: 400; hoverEnabled: true; cursorShape: Qt.SizeHorCursor; onPositionChanged: mouse => root.moment = Math.max(0, Math.min(1, mouse.x / width)) }
    Column {
        y: 462; width: 690
        Option { path: "motion.enabled" }
        Option { path: "motion.speed" }
        Option { path: "motion.cell" }
        Option { path: "motion.windows" }
        Option { path: "motion.workspaces" }
        Option { path: "motion.drift" }
    }
    Column {
        x: 770; y: 462; width: 690
        Option { path: "motion.pictures" }
        Option { path: "motion.restless" }
        Option { path: "motion.saver" }
        Option { path: "motion.driftSaver" }
        Option { path: "media.coverEffect" }
        Option { path: "lock.effects" }
        Item {
            width: 690; height: 66
            Title { y: 20; text: "Cost right now" }
            Title { id: cost; x: 190; y: 2; font.pixelSize: 46; text: S.Settings.cost < 0 ? "..." : Math.round(S.Settings.cost * 100) + "%" }
            Small { x: cost.x + cost.implicitWidth + 20; y: 12; lineHeight: 1.3; font.pixelSize: 13; text: "of one processor core, for the whole\nshell with this page moving" }
        }
    }
}
