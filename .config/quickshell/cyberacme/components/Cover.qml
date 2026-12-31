import QtQuick
import qs.theme
import qs.services

// An album cover, plain or as moving data (the switch is in the music popout). A note stands in when there is none.
Rectangle {
    id: root
    property alias source: picture.source
    color: Theme.tile
    Glyph { anchors.centerIn: parent; width: root.width / 4; height: width; name: "music"; color: Theme.dim; visible: !picture.ready }
    Picture { id: picture; anchors.fill: parent; detail: Qt.size(500, 500); effect: Media.coverEffect }
}
