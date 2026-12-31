import QtQuick
import qs.theme

// An album cover: a plain picture, with no effects. A note stands in when there is none.
Rectangle {
    id: root
    property string source
    color: Theme.tile
    Glyph { anchors.centerIn: parent; width: root.width / 4; height: width; name: "music"; color: Theme.dim; visible: !picture.visible }
    Image {
        id: picture
        anchors.fill: parent
        visible: root.source !== "" && status !== Image.Error
        source: root.source; asynchronous: true; cache: false; retainWhileLoading: true
        fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(500, 500); mipmap: true
    }
}
