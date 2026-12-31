import QtQuick
import qs.theme

// Text. role: "display" for headings and big numbers, "mono" for readings, "text" for sentences.
Text {
    property string role: "mono"
    font.family: role === "display" ? Theme.display : role === "text" ? Theme.text : Theme.mono
    font.bold: role === "display"
    font.pixelSize: Theme.normal
    color: Theme.bone
    textFormat: Text.PlainText
    elide: Text.ElideRight
}
