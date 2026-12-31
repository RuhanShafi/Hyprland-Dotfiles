import QtQuick
import qs.services as S

// Up to four copied picture files, side by side, plain and whole.
Grid {
    id: root
    property var list: []              // paths
    columns: 2; spacing: 4
    Repeater {
        model: root.list
        Image {
            required property string modelData
            width: (root.width - 4) / 2; height: root.list.length > 2 ? (root.height - 4) / 2 : root.height
            source: S.Clipboard.address(modelData); sourceSize.width: 800; fillMode: Image.PreserveAspectFit; asynchronous: true; autoTransform: true; mipmap: true
        }
    }
}
