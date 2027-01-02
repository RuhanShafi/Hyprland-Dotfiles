import QtQuick
import Quickshell
import qs.theme
import qs.config
import qs.components
import qs.services as S

// Processor, memory, heat, storage and the busiest apps.
Sections {
    id: root
    name: "system"
    parts: ({ cpu: cpu, memory: memory, heat: heat, storage: storage, apps: apps, btop: btop })
    readonly property var d: S.SystemDetails.data
    Component.onCompleted: S.SystemDetails.wanted = true
    Component.onDestruction: S.SystemDetails.wanted = false

    component Heat: Item {
        property string name
        property string icon: "temperature"
        property real level
        property string words
        property bool hot: false
        height: 74
        Glyph { width: 20; height: 20; name: parent.icon }
        Label { x: 28; y: 1; role: "display"; font.pixelSize: 16; text: parent.name }
        SegmentBar { y: 31; width: parent.width - 2; height: 18; count: Math.round(width / 8); value: parent.level; color: parent.hot ? Theme.signal : Theme.bone }
        Label { y: 57; width: parent.width + 14; font.pixelSize: 14; text: parent.words; color: parent.hot ? Theme.signal : Theme.bone }
    }

    Component {
        id: cpu
        Item {
            id: box
            readonly property bool slim: width < 560
            readonly property real cx: slim ? 0 : 236
            readonly property real cy: slim ? 122 : 6
            implicitHeight: slim ? 262 : 139
            Label { role: "display"; font.pixelSize: 18; text: "Processor" }
            Label { y: 26; width: box.slim ? box.width : 220; font.pixelSize: 14; text: root.d?.model ?? S.SystemDetails.problem; color: Theme.quiet }
            Label { x: -2; y: 50; width: box.slim ? box.width : 230; role: "display"; font.pixelSize: 62; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 30; text: Math.round((root.d?.cpu ?? 0) * 100) + "%" }
            Row {
                id: bars
                x: box.cx; y: box.cy
                readonly property int many: Math.max(1, threads.count)
                readonly property real wide: box.width - box.cx
                spacing: box.slim ? 2 : Math.max(2, Math.round(110 / many))
                Repeater {
                    id: threads
                    model: root.d?.threads.length ?? 0
                    Column {
                        id: thread
                        required property int index
                        readonly property int lit: Math.max(1, Math.round((root.d?.threads[index] ?? 0) * 12))
                        readonly property bool busy: lit >= 7
                        spacing: 3
                        Repeater {
                            model: 12
                            Rectangle {
                                required property int index
                                width: box.slim ? Math.max(2, Math.floor((bars.wide + 2) / bars.many) - 2) : Math.floor((456 - 15 * 7) / 16); height: 6
                                color: 12 - index <= thread.lit ? (thread.busy ? Theme.accent : Theme.bone) : Theme.tile
                            }
                        }
                    }
                }
            }
            Label { x: box.cx; y: box.cy + 116; width: box.width - x - 70; font.pixelSize: 14; text: threads.count + " threads" + (box.width > 400 ? ", one column each" : ""); color: Theme.quiet }
            Label { anchors.right: parent.right; y: box.cy + 116; font.pixelSize: 14; text: (root.d?.speed ?? 0).toFixed(1) + " GHz"; color: Theme.quiet }
        }
    }
    Component {
        id: memory
        Item {
            id: box
            readonly property bool slim: width < 560
            readonly property real cx: slim ? 0 : 236
            readonly property real cy: slim ? 122 : 4
            readonly property real wide: width - cx
            readonly property int across: Math.max(4, Math.min(41, Math.floor((wide + 3) / 11)))
            implicitHeight: cy + 70 + names.height + (slim ? 46 : 25)
            // Memory by app: one square per slice, in columns.
            readonly property var parts: {
                if (!root.d) return [];
                const apps = [...root.d.apps].sort((a, b) => b.memory - a.memory).slice(0, 3);
                const named = apps.reduce((sum, a) => sum + a.memory, 0), used = Math.max(root.d.used, named);
                return [...apps.map((a, i) => ({ name: S.SystemDetails.title(a.name), size: a.memory, color: [Theme.accent, Theme.music, Theme.bone][i] })),
                    { name: "Other", size: used - named, color: Theme.steel },
                    { name: "Cache", size: Math.max(0, root.d.total - used - root.d.free), color: Theme.dim }];
            }
            Label { role: "display"; font.pixelSize: 18; text: "Memory" }
            Label { x: -2; y: 28; width: box.slim ? box.width : 230; role: "display"; font.pixelSize: 56; text: root.d ? S.SystemDetails.gb(root.d.used) : "" }
            Label { y: 94; font.pixelSize: 14; text: "of " + (root.d ? S.SystemDetails.gb(root.d.total) : "") + " GB"; color: Theme.quiet }
            Grid {
                x: box.cx; y: box.cy; rows: 4; columns: box.across; flow: Grid.TopToBottom; spacing: 3
                Repeater {
                    model: box.across * 4
                    Rectangle {
                        required property int index
                        width: 8; height: 13
                        color: {
                            let at = (index + 0.5) / (box.across * 4) * (root.d?.total ?? 1);
                            for (const part of box.parts) { if (at < part.size) return part.color; at -= part.size; }
                            return Theme.tile;
                        }
                    }
                }
            }
            Flow {
                id: names
                x: box.cx; y: box.cy + 70; width: box.wide + 14; spacing: 14
                Repeater {
                    model: 5
                    Row {
                        required property int index
                        spacing: 6
                        Rectangle { width: 10; height: 10; y: 4; color: box.parts[parent.index]?.color ?? "transparent" }
                        Label { width: Math.min(implicitWidth, 84); font.pixelSize: 13; text: box.parts[parent.index]?.name ?? ""; color: Theme.quiet }
                    }
                }
            }
            readonly property real sy: names.y + Math.max(17, names.height) + 8
            Label { x: box.cx; y: box.sy; font.pixelSize: 14; text: "Swap"; color: Theme.quiet }
            SegmentBar { x: box.cx + (box.slim ? 0 : 44); y: box.sy + (box.slim ? 25 : 2); width: box.width - x - (box.slim ? 0 : 142); height: 13; count: Math.round(width / 8); value: root.d ? root.d.swapUsed / Math.max(1, root.d.swapTotal) : 0; color: Theme.steel }
            Label { anchors.right: parent.right; y: box.sy; font.pixelSize: 14; text: root.d ? S.SystemDetails.gb(root.d.swapUsed) + " of " + S.SystemDetails.gb(root.d.swapTotal) + " GB" : ""; color: Theme.quiet }
        }
    }
    Component {
        id: heat
        Item {
            id: box
            implicitHeight: grid.height
            Grid {
                id: grid
                readonly property int across: box.width > 640 ? 4 : box.width > 290 ? 2 : 1
                columns: across; columnSpacing: 27; rowSpacing: 16
                readonly property real one: (box.width - 27 * (across - 1)) / across
                function heat(v) { return Math.round(v / 1000) + "°C"; }
                Heat { width: grid.one; visible: (root.d?.cpuHeat ?? null) !== null; name: "CPU"; level: (root.d?.cpuHeat ?? 0) / 100000; hot: level * 100 >= Config.temperature.critical; words: grid.heat(root.d?.cpuHeat ?? 0) }
                Heat { width: grid.one; visible: (root.d?.gpuHeat ?? null) !== null; name: "Graphics"; level: (root.d?.gpuHeat ?? 0) / 100000; hot: level >= 0.9; words: grid.heat(root.d?.gpuHeat ?? 0) + ((root.d?.gpuBusy ?? null) !== null ? ", " + root.d.gpuBusy + "% busy" : "") }
                Heat { width: grid.one; visible: (root.d?.ssdHeat ?? null) !== null; name: "SSD"; icon: "storage"; level: (root.d?.ssdHeat ?? 0) / 85000; hot: level >= 0.9; words: grid.heat(root.d?.ssdHeat ?? 0) }
                Heat { width: grid.one; visible: (root.d?.fan ?? null) !== null; name: "Fan"; icon: "fan"; level: (root.d?.fan ?? 0) / 7000; words: root.d?.fan > 0 ? Number(root.d.fan).toLocaleString(Qt.locale("en_AU"), "f", 0) + " rpm" : "Off" }
            }
        }
    }
    Component {
        id: storage
        Item {
            id: box
            readonly property bool slim: width < 440
            readonly property real full: root.d ? 1 - root.d.diskFree / root.d.diskTotal : 0
            readonly property bool tight: full > 0.93
            implicitHeight: slim ? 86 : 22
            Glyph { width: 22; height: 22; name: "storage" }
            Label { x: 32; y: 1; role: "display"; font.pixelSize: 18; text: "Storage" }
            SegmentBar { x: box.slim ? 0 : 154; y: box.slim ? 32 : 0; width: box.width - x - (box.slim ? 0 : 148); height: 22; count: Math.round(width / 8.1); value: box.full; color: box.tight ? Theme.signal : Theme.bone }
            Label { x: box.slim ? 0 : box.width - width; y: box.slim ? 64 : 2; font { bold: true; pixelSize: 14 } text: root.d ? Math.round(root.d.diskFree / 1073741824) + " GB free" : ""; color: box.tight ? Theme.signal : Theme.bone }
        }
    }
    Component {
        id: apps
        Item {
            id: busiest
            readonly property int many: S.Menus.get("system", "apps", "rows")
            readonly property bool slim: width < 560
            implicitHeight: 20 + many * 40
            property string sort: "cpu"
            property var rows: []
            // The order holds still under the pointer, so Close never moves to another app.
            function arrange() {
                if (!root.d) return;
                const fresh = [...root.d.apps].sort((a, b) => b[sort] - a[sort]).slice(0, many);
                rows = still.hovered && rows.length === many ? rows.map(r => root.d.apps.find(a => a.name === r.name) ?? r) : fresh;
            }
            onSortChanged: arrange()
            onManyChanged: arrange()
            Connections { target: root; function onDChanged() { busiest.arrange(); } }
            Component.onCompleted: arrange()
            HoverHandler { id: still }

            Label { y: 0; visible: !busiest.slim; role: "display"; font.pixelSize: 18; text: "Busiest apps" }
            component Order: Press {
                property string by
                y: -7; base: Theme.panel; bare: true; height: 32; width: busiest.slim ? 100 : 118
                readonly property bool on: busiest.sort === by
                onPressed: busiest.sort = by
                Label { anchors { right: parent.right; rightMargin: busiest.slim ? 6 : 14; verticalCenter: parent.verticalCenter } font { bold: parent.parent.on; pixelSize: 14 } text: parent.parent.by === "cpu" ? "Processor" : "Memory"; color: parent.parent.lit ? Theme.ink : parent.parent.on ? Theme.acid : Theme.quiet }
            }
            Label { visible: busiest.slim; role: "display"; font.pixelSize: 18; text: "Apps" }
            Order { x: busiest.width - (busiest.slim ? 202 : 323); by: "cpu" }
            Order { x: busiest.width - (busiest.slim ? 98 : 201); by: "memory" }
            Repeater {
                model: busiest.many
                Rectangle {
                    id: row
                    required property int index
                    readonly property var app: busiest.rows[index] ?? null
                    readonly property bool lit: over.hovered || (close.activeFocus && S.Popouts.keys)
                    readonly property color front: lit ? Theme.ink : Theme.bone
                    readonly property bool closable: app !== null && S.SystemDetails.windows(app).length > 0
                    readonly property bool stuck: app !== null && S.SystemDetails.stuck(app)
                    readonly property real from: busiest.width - (busiest.slim ? 202 : 332)   // the first number
                    visible: app !== null
                    x: -10; y: 29 + index * 40; width: parent.width + 20; height: 38; color: lit ? Theme.bone : "transparent"
                    HoverHandler { id: over }
                    AppGlyph { x: 10; y: 9; width: 20; height: 20; app: row.app?.name ?? "-"; color: row.front }
                    Label { x: 44; width: row.from - 40; anchors.verticalCenter: parent.verticalCenter; role: "display"; font.pixelSize: 16; text: row.app ? S.SystemDetails.title(row.app.name) : ""; color: row.front }
                    Label { x: row.from + 10 + (busiest.slim ? 0 : 12); width: busiest.slim ? 94 : 100; anchors.verticalCenter: parent.verticalCenter; horizontalAlignment: Text.AlignRight; font { bold: true; pixelSize: 14 } text: ((row.app?.cpu ?? 0) * 100).toFixed(1) + "%"; color: row.front }
                    Label { visible: !busiest.slim || !close.visible; x: busiest.slim ? row.width - 110 : row.from + 144; width: 100; anchors.verticalCenter: parent.verticalCenter; horizontalAlignment: Text.AlignRight; font { bold: true; pixelSize: 14 } text: S.SystemDetails.gb(row.app?.memory ?? 0) + " GB"; color: row.front }
                    Press {
                        id: close
                        visible: row.closable && (row.lit || row.stuck); activeFocusOnTab: row.closable
                        anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
                        height: 28; width: 92; size: 13; base: Theme.ink; danger: row.stuck
                        text: row.stuck ? "Force quit" : S.SystemDetails.closing[row.app?.name] !== undefined ? "Closing" : "Close"
                        onPressed: S.SystemDetails.close(row.app)
                    }
                }
            }
        }
    }
    Component { id: btop; Footer { implicitHeight: 45; text: "Open btop"; inset: 24; onPressed: { Quickshell.execDetached(["kitty", "btop"]); S.Popouts.close(); } } }
}
