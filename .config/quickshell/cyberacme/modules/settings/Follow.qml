import QtQuick
import qs.config
import qs.components
import qs.services as S

// What else takes the shell's colours.
Line {
    name: "Colours go to"
    note: Config.colours.apps ? "Some apps need a restart" : "Apps have what they had before"
    Row {
        anchors { right: parent.right; verticalCenter: parent.verticalCenter } spacing: 4
        Repeater {
            model: [["Terminal", "colours.terminal"], ["GTK and Qt apps", "colours.apps"], ["Font in apps", "colours.appsFont"]]
            Press {
                required property var modelData
                height: 36; size: 13; text: modelData[0]; enabled: modelData[1] !== "colours.appsFont" || Config.colours.apps
                selected: enabled && Config.value(modelData[1]); onPressed: S.Settings.set(modelData[1], !Config.value(modelData[1]))
            }
        }
    }
}
