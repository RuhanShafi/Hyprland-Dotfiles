import QtQuick
import Quickshell
import qs.theme
import qs.config
import qs.components
import qs.services as S

// The date, a month and a timer.
Item {
    id: root
    readonly property color line: Theme.bone
    SystemClock { id: clock; precision: SystemClock.Seconds }
    readonly property date today: clock.date
    property int year: today.getFullYear()
    property int month: today.getMonth()
    // Weeks start on Monday. A week belongs to the year of its Thursday.
    readonly property date first: { const d = new Date(year, month, 1); return new Date(year, month, 1 - (d.getDay() + 6) % 7); }
    readonly property int rows: Math.ceil(((new Date(year, month, 1).getDay() + 6) % 7 + new Date(year, month + 1, 0).getDate()) / 7)
    implicitHeight: 252 + rows * 46 + 18 + 96 + 52
    function week(d) {
        const t = new Date(d.getFullYear(), d.getMonth(), d.getDate() - (d.getDay() + 6) % 7 + 3), start = new Date(t.getFullYear(), 0, 4);
        return 1 + Math.round(((t - start) / 86400000 - 3 + (start.getDay() + 6) % 7) / 7);
    }
    function turn(by) { const d = new Date(year, month + by, 1); year = d.getFullYear(); month = d.getMonth(); grid.again(); }
    readonly property int length: Math.round((new Date(today.getFullYear() + 1, 0, 1) - new Date(today.getFullYear(), 0, 1)) / 86400000)
    readonly property int day: Math.round((new Date(today.getFullYear(), today.getMonth(), today.getDate()) - new Date(today.getFullYear(), 0, 1)) / 86400000) + 1

    Label { x: 20; y: 8; role: "display"; font.pixelSize: 112; text: root.today.getDate() }
    Label { x: 262; y: 28; width: 350; role: "display"; font.pixelSize: 30; text: Qt.formatDate(root.today, "dddd") }
    Label { x: 263; y: 66; font.pixelSize: 17; text: Qt.formatDate(root.today, "MMMM yyyy") }
    Label { x: 263; y: 96; width: 350; font.pixelSize: 14; color: Theme.quiet; text: "Week " + root.week(root.today) + ". " + (root.day === root.length ? "Last day of the year." : (root.length - root.day) + " days left this year.") }
    // The year so far.
    Row {
        x: 25; y: 140; spacing: 3
        Repeater {
            model: 73
            Rectangle {
                required property int index
                readonly property int here: Math.ceil(root.day / root.length * 73) - 1
                width: 5; height: 14; color: index === here ? Theme.acid : index < here ? Theme.bone : Theme.dim
            }
        }
    }
    Label { x: 25; y: 182; role: "display"; font.pixelSize: 19; text: Qt.formatDate(new Date(root.year, root.month, 1), root.year === root.today.getFullYear() ? "MMMM" : "MMMM yyyy") }
    Row {
        anchors { right: parent.right; rightMargin: 24 } y: 175; spacing: 6
        Press { text: "Today"; enabled: root.month !== root.today.getMonth() || root.year !== root.today.getFullYear(); onPressed: { root.year = root.today.getFullYear(); root.month = root.today.getMonth(); grid.again(); } }
        Press { width: 34; icon: "chevron-left"; onPressed: root.turn(-1) }
        Press { width: 34; icon: "chevron-right"; onPressed: root.turn(1) }
    }
    Repeater {
        model: ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
        Label { required property int index; required property string modelData; x: 76 + index * 77; y: 222; width: 73; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 14; text: modelData; color: Theme.quiet }
    }
    Build {
        id: grid
        x: 24; y: 248; width: 590; height: root.rows * 46; from: Qt.vector2d(0, -1)
        Repeater {
            model: root.rows
            Label { required property int index; y: index * 46; width: 34; height: 42; verticalAlignment: Text.AlignVCenter; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 14; color: Theme.quiet
                text: root.week(new Date(root.first.getFullYear(), root.first.getMonth(), root.first.getDate() + index * 7)) }
        }
        Repeater {
            model: root.rows * 7
            Rectangle {
                id: cell
                required property int index
                readonly property date day: new Date(root.first.getFullYear(), root.first.getMonth(), root.first.getDate() + index)
                readonly property bool inside: day.getMonth() === root.month
                readonly property bool now: day.toDateString() === root.today.toDateString()
                x: 52 + index % 7 * 77; y: Math.floor(index / 7) * 46; width: 73; height: 42
                color: now ? Theme.acid : inside ? Theme.tile : "transparent"
                Label { anchors.centerIn: parent; role: cell.inside ? "display" : "mono"; font.pixelSize: 17; text: cell.day.getDate()
                    color: cell.now ? Theme.ink : !cell.inside ? Theme.dim : cell.index % 7 > 4 ? Theme.quiet : Theme.bone }
            }
        }
    }
    Rectangle {
        x: 3; y: 252 + root.rows * 46 + 14; width: root.width - 6; height: 96; color: Theme.panel
        Label { x: 22; y: 16; role: "display"; font.pixelSize: 18; text: "Timer" }
        Label { x: 22; y: 44; width: 190; font.pixelSize: 14; lineHeight: 1.15; wrapMode: Text.WordWrap; color: S.Countdown.running ? Theme.acid : Theme.quiet; text: S.Countdown.running ? S.Countdown.text + " left" : "Shows on the clock while it runs" }
        Row {
            anchors { right: parent.right; rightMargin: 21; verticalCenter: parent.verticalCenter } spacing: 8
            Repeater {
                model: [5, 15, 25, 60]
                Press { required property int modelData; width: S.Countdown.running ? 74 : 90; height: 46; text: modelData === 60 ? "1 hour" : modelData + " min"; size: S.Countdown.running ? 13 : 14; selected: S.Countdown.minutes === modelData; onPressed: S.Countdown.start(modelData) }
            }
            Press { visible: S.Countdown.running; width: 62; height: 46; text: "Stop"; danger: true; size: 13; onPressed: S.Countdown.stop() }
        }
    }
    Label { x: 25; anchors { bottom: parent.bottom; bottomMargin: 18 } font.pixelSize: 14; text: Qt.formatDateTime(root.today, "t") + " time zone"; color: Theme.quiet }
    Label { anchors { right: parent.right; rightMargin: 24; bottom: parent.bottom; bottomMargin: 18 } text: Qt.formatTime(root.today, "HH:mm:ss") }
}
