import QtQuick
import qs.theme
import qs.config
import qs.components
import qs.modules.settings
import qs.services as S

Item {
    id: root
    readonly property int pinned: S.Clipboard.all.filter(i => i.pinned).length
    Grid { columns: 8; spacing: 6; Repeater { model: 24; Shot { required property int index; width: 177; height: 100; source: S.Settings.shot(index); cell: 3; raw: index % 7 === 3 } } }
    Block {
        y: 236; width: Math.max(610, place.implicitWidth + 60); height: 76; topRight: 24
        Title { id: place; x: 20; y: 12; font.pixelSize: 27; text: Config.session.pictures }
        Small { x: 20; y: 48; text: S.Settings.files.length === 0 ? "No pictures found in here" : S.Settings.files.length + " pictures" + (S.Launcher.library.length > 0 ? ". " + S.Launcher.library.length + " are the right shape for the launcher" : "") }
    }
    Column {
        y: 346; width: 690
        Title { font.pixelSize: 30; text: "Pictures"; height: 48 }
        Line { path: "session.pictures"; name: "Folder"; Press { anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: "Choose folder"; base: Theme.bone; onPressed: S.Settings.ask("folder") } }
        Option { path: "launcher.pictures" }
        Option { path: "launcher.maxMb" }
        Line { name: "Skipped at this size"; note: "They still work as wallpapers in skwd"; Title { anchors { right: parent.right; verticalCenter: parent.verticalCenter } font.pixelSize: 22; text: S.Settings.skipped } }
        Item { visible: S.Agenda.present; width: 1; height: 22 }
        Title { visible: S.Agenda.present; font.pixelSize: 30; text: "Calendar"; height: 48 }
        Option { visible: S.Agenda.present; path: "calendar.soon"; room: 130; span: 0.4 }
        Option { visible: S.Agenda.present; path: "calendar.stay" }
        Line { visible: S.Agenda.present; name: "Remind and sync in the background"; note: "Off only does it while Calinator is open"; Switch { anchors { right: parent.right; verticalCenter: parent.verticalCenter } on: S.Agenda.service; onToggled: on => S.Agenda.setService(on) } }
    }
    Column {
        x: 770; y: 346; width: 690
        Title { font.pixelSize: 30; text: "Launcher"; height: 48 }
        Option { path: "launcher.start" }
        Option { path: "launcher.often" }
        Option { path: "launcher.web" }
        Item { width: 1; height: 22 }
        Title { font.pixelSize: 30; text: "Clipboard"; height: 48 }
        Option { path: "clipboard.keep" }
        Line {
            name: "Kept now"; note: S.Clipboard.all.length + (S.Clipboard.all.length === 1 ? " thing, " : " things, ") + root.pinned + " pinned"
            Press { anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: "Clear all but pinned"; danger: true; enabled: S.Clipboard.all.length > root.pinned; onPressed: S.Clipboard.clear() }
        }
    }
}
