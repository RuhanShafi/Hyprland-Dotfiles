import QtQuick
import qs.services
import qs.modules.bar

// Room between widgets. One that fills shares what is left with the others that do.
BarItem {
    id: root
    readonly property string size: Widgets.get(moduleId, "size") ?? "fill"
    readonly property int room: ({ small: 16, medium: 48, large: 120 })[size] ?? 40
    stretch: size === "fill"; interactive: false; highlight: false
    implicitWidth: bar.horizontal ? room : 48; implicitHeight: room
}
