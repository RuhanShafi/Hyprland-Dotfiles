import QtQuick
import Quickshell
import qs.theme
import qs.config
import qs.components
import qs.services as S

// Processor, memory, heat, storage and the busiest apps.
Item {
    id: root
    readonly property var d: S.SystemDetails.data
    implicitHeight: d ? body.y + body.height : 200
    Component.onCompleted: S.SystemDetails.wanted = true
    Component.onDestruction: S.SystemDetails.wanted = false
    Label { visible: !root.d; x: 24; y: 40; text: S.SystemDetails.problem || "Reading the system"; color: Theme.quiet }

    component Line: Rectangle { x: 24; width: root.width - 48; height: 1; color: Theme.line }
    component Heat: Item {
        property string name
        property string icon: "temperature"
        property real level
        property string words
        property bool hot: false
        width: 146; height: 74
        Glyph { width: 20; height: 20; name: parent.icon }
        Label { x: 28; y: 1; role: "display"; font.pixelSize: 16; text: parent.name }
        SegmentBar { y: 31; width: 144; height: 18; count: 18; value: parent.level; color: parent.hot ? Theme.signal : Theme.bone }
        Label { y: 57; width: 160; font.pixelSize: 14; text: parent.words; color: parent.hot ? Theme.signal : Theme.bone }
    }

    Item {
        id: body
        visible: root.d !== null
        width: root.width; height: 690 + 48

        Label { x: 24; y: 24; role: "display"; font.pixelSize: 18; text: "Processor" }
        Label { x: 24; y: 50; width: 220; font.pixelSize: 14; text: root.d?.model ?? ""; color: Theme.quiet }
        Label { x: 22; y: 74; width: 230; role: "display"; font.pixelSize: 62; text: Math.round((root.d?.cpu ?? 0) * 100) + "%" }
        Row {
            x: 260; y: 30; spacing: Math.max(2, Math.round(110 / Math.max(1, threads.count)))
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
                            width: Math.floor((456 - 15 * 7) / 16); height: 6
                            color: 12 - index <= thread.lit ? (thread.busy ? Theme.accent : Theme.bone) : Theme.tile
                        }
                    }
                }
            }
        }
        Label { x: 260; y: 146; font.pixelSize: 14; text: threads.count + " threads, one column each"; color: Theme.quiet }
        Label { anchors { right: parent.right; rightMargin: 24 } y: 146; font.pixelSize: 14; text: (root.d?.speed ?? 0).toFixed(1) + " GHz"; color: Theme.quiet }
        Line { y: 178 }

        // Memory by app: one square per slice, in columns.
        readonly property var parts: {
            if (!root.d) return [];
            const apps = [...root.d.apps].sort((a, b) => b.memory - a.memory).slice(0, 3);
            const named = apps.reduce((sum, a) => sum + a.memory, 0), used = Math.max(root.d.used, named);
            return [...apps.map((a, i) => ({ name: S.SystemDetails.title(a.name), size: a.memory, color: [Theme.accent, Theme.music, Theme.bone][i] })),
                { name: "Other", size: used - named, color: Theme.steel },
                { name: "Cache", size: Math.max(0, root.d.total - used - root.d.free), color: Theme.dim }];
        }
        Label { x: 24; y: 194; role: "display"; font.pixelSize: 18; text: "Memory" }
        Label { x: 22; y: 222; width: 230; role: "display"; font.pixelSize: 56; text: root.d ? S.SystemDetails.gb(root.d.used) : "" }
        Label { x: 24; y: 288; font.pixelSize: 14; text: "of " + (root.d ? S.SystemDetails.gb(root.d.total) : "") + " GB"; color: Theme.quiet }
        Grid {
            x: 260; y: 198; rows: 4; columns: 41; flow: Grid.TopToBottom; spacing: 3
            Repeater {
                model: 164
                Rectangle {
                    required property int index
                    width: 8; height: 13
                    color: {
                        let at = (index + 0.5) / 164 * (root.d?.total ?? 1);
                        for (const part of body.parts) { if (at < part.size) return part.color; at -= part.size; }
                        return Theme.tile;
                    }
                }
            }
        }
        Row {
            x: 260; y: 268; spacing: 14
            Repeater {
                model: 5
                Row {
                    required property int index
                    spacing: 6
                    Rectangle { width: 10; height: 10; y: 4; color: body.parts[parent.index]?.color ?? "transparent" }
                    Label { width: Math.min(implicitWidth, 84); font.pixelSize: 13; text: body.parts[parent.index]?.name ?? ""; color: Theme.quiet }
                }
            }
        }
        Label { x: 260; y: 293; font.pixelSize: 14; text: "Swap"; color: Theme.quiet }
        SegmentBar { x: 304; y: 295; width: 270; height: 13; count: 34; value: root.d ? root.d.swapUsed / Math.max(1, root.d.swapTotal) : 0; color: Theme.steel }
        Label { anchors { right: parent.right; rightMargin: 24 } y: 293; font.pixelSize: 14; text: root.d ? S.SystemDetails.gb(root.d.swapUsed) + " of " + S.SystemDetails.gb(root.d.swapTotal) + " GB" : ""; color: Theme.quiet }
        Line { y: 324 }

        Row {
            x: 24; y: 342; spacing: 27
            function heat(v) { return Math.round(v / 1000) + "°C"; }
            Heat { visible: (root.d?.cpuHeat ?? null) !== null; name: "CPU"; level: (root.d?.cpuHeat ?? 0) / 100000; hot: level * 100 >= Config.temperature.critical; words: parent.heat(root.d?.cpuHeat ?? 0) }
            Heat { visible: (root.d?.gpuHeat ?? null) !== null; name: "Graphics"; level: (root.d?.gpuHeat ?? 0) / 100000; hot: level >= 0.9; words: parent.heat(root.d?.gpuHeat ?? 0) + ((root.d?.gpuBusy ?? null) !== null ? ", " + root.d.gpuBusy + "% busy" : "") }
            Heat { visible: (root.d?.ssdHeat ?? null) !== null; name: "SSD"; icon: "storage"; level: (root.d?.ssdHeat ?? 0) / 85000; hot: level >= 0.9; words: parent.heat(root.d?.ssdHeat ?? 0) }
            Heat { visible: (root.d?.fan ?? null) !== null; name: "Fan"; icon: "fan"; level: (root.d?.fan ?? 0) / 7000; words: root.d?.fan > 0 ? Number(root.d.fan).toLocaleString(Qt.locale("en_AU"), "f", 0) + " rpm" : "Off" }
        }
        Line { y: 430 }

        readonly property real full: root.d ? 1 - root.d.diskFree / root.d.diskTotal : 0
        readonly property bool tight: full > 0.93
        Glyph { x: 24; y: 446; width: 22; height: 22; name: "storage" }
        Label { x: 56; y: 447; role: "display"; font.pixelSize: 18; text: "Storage" }
        SegmentBar { x: 178; y: 446; width: 390; height: 22; count: 48; value: body.full; color: body.tight ? Theme.signal : Theme.bone }
        Label { anchors { right: parent.right; rightMargin: 24 } y: 448; font { bold: true; pixelSize: 14 } text: root.d ? Math.round(root.d.diskFree / 1073741824) + " GB free" : ""; color: body.tight ? Theme.signal : Theme.bone }

        Rectangle {
            id: busiest
            x: 3; y: 484; width: root.width - 6; height: 206; color: Theme.panel
            property string sort: "cpu"
            property var rows: []
            // The order holds still under the pointer, so Close never moves to another app.
            function arrange() {
                if (!root.d) return;
                const fresh = [...root.d.apps].sort((a, b) => b[sort] - a[sort]).slice(0, 4);
                rows = still.hovered ? rows.map(r => root.d.apps.find(a => a.name === r.name) ?? r) : fresh;
            }
            onSortChanged: arrange()
            Connections { target: root; function onDChanged() { busiest.arrange(); } }
            Component.onCompleted: arrange()
            HoverHandler { id: still }

            Label { x: 21; y: 13; role: "display"; font.pixelSize: 18; text: "Busiest apps" }
            component Order: Press {
                property string by
                y: 6; base: Theme.panel; bare: true; height: 32; width: 118
                readonly property bool on: busiest.sort === by
                onPressed: busiest.sort = by
                Label { anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } font { bold: parent.parent.on; pixelSize: 14 } text: parent.parent.by === "cpu" ? "Processor" : "Memory"; color: parent.parent.lit ? Theme.ink : parent.parent.on ? Theme.acid : Theme.quiet }
            }
            Order { x: 390; by: "cpu" }
            Order { x: 512; by: "memory" }
            Repeater {
                model: 4
                Rectangle {
                    id: row
                    required property int index
                    readonly property var app: busiest.rows[index] ?? null
                    readonly property bool lit: over.hovered || (close.activeFocus && S.Popouts.keys)
                    readonly property color front: lit ? Theme.ink : Theme.bone
                    readonly property bool closable: app !== null && S.SystemDetails.windows(app).length > 0
                    readonly property bool stuck: app !== null && S.SystemDetails.stuck(app)
                    visible: app !== null
                    x: 12; y: 42 + index * 40; width: parent.width - 24; height: 38; color: lit ? Theme.bone : "transparent"
                    HoverHandler { id: over }
                    AppGlyph { x: 10; y: 9; width: 20; height: 20; app: row.app?.name ?? "-"; color: row.front }
                    Label { x: 44; width: 300; anchors.verticalCenter: parent.verticalCenter; role: "display"; font.pixelSize: 16; text: row.app ? S.SystemDetails.title(row.app.name) : ""; color: row.front }
                    Label { x: 382; width: 100; anchors.verticalCenter: parent.verticalCenter; horizontalAlignment: Text.AlignRight; font { bold: true; pixelSize: 14 } text: ((row.app?.cpu ?? 0) * 100).toFixed(1) + "%"; color: row.front }
                    Label { x: 504; width: 100; anchors.verticalCenter: parent.verticalCenter; horizontalAlignment: Text.AlignRight; font { bold: true; pixelSize: 14 } text: S.SystemDetails.gb(row.app?.memory ?? 0) + " GB"; color: row.front }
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
        Footer { x: 28; y: 690; width: root.width - 31; height: 45; inset: 2; text: "Open btop"; onPressed: { Quickshell.execDetached(["kitty", "btop"]); S.Popouts.close(); } }
    }
}
